// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";
import {ISwapRouter} from "@uniswap/v3-periphery/contracts/interfaces/ISwapRouter.sol";

import {DeepYieldMain} from "../src/DeepYieldMain.sol";
import {DeepYieldController} from "../src/DeppYieldController.sol";
import {TickMath} from "../src/libraries/TickMath.sol";
import {
    IDeepYield,
    IMasterchefV3,
    INonfungiblePositionManager,
    IPancakeV3Factory,
    IPancakeV3Pool
} from "../src/interfaces/interfaces.sol";

interface IPancakeV3ForkPool is IPancakeV3Pool {
    function tickSpacing() external view returns (int24);
}

/// @notice Reproducible BSC mainnet-fork rehearsal against the canonical
/// Pancake V3 USDT/WBNB dependencies. It never broadcasts a transaction.
///
/// Run:
/// RUN_BSC_FORK=true \
/// BSC_FORK_RPC=https://bsc-mainnet.public.blastapi.io \
/// BSC_FORK_BLOCK=119140600 \
/// forge test --match-contract DeepYieldBscForkTest -vv
contract DeepYieldBscForkTest is Test {
    address internal constant USDT = 0x55d398326f99059fF775485246999027B3197955;
    address internal constant WBNB = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c;
    address internal constant FACTORY = 0x0BFbCF9fa4f9C56B0F40a671Ad40E0805A091865;
    address internal constant POOL = 0x172fcD41E0913e95784454622d1c3724f546f849;
    address internal constant NFPM = 0x46A15B0b27311cedF172AB29E4f4766fbE7F4364;
    address internal constant SWAP_ROUTER = 0x1b81D678ffb9C0263b24A97847620C99d213eB14;
    address internal constant MASTERCHEF = 0x556B9306565093C855AEA9AE92A594704c2Cd59e;

    uint256 internal constant PINNED_BSC_BLOCK = 119_140_600;
    uint24 internal constant POOL_FEE = 100;
    uint16 internal constant MAX_EXECUTION_LOSS_BPS = 300;
    uint256 internal constant BPS = 10_000;
    uint256 internal constant Q96 = 1 << 96;

    address internal treasury = makeAddr("fork-treasury");
    address internal attacker = makeAddr("fork-attacker");
    bool internal forkEnabled;

    function setUp() public {
        if (!vm.envOr("RUN_BSC_FORK", false)) return;
        string memory rpc = vm.envOr("BSC_FORK_RPC", string("https://bsc-mainnet.public.blastapi.io"));
        uint256 forkBlock = vm.envOr("BSC_FORK_BLOCK", PINNED_BSC_BLOCK);
        vm.createSelectFork(rpc, forkBlock);
        require(block.chainid == 56, "wrong fork chain");
        forkEnabled = true;
        emit log_named_uint("BSC fork block", block.number);
    }

    modifier whenFork() {
        if (!forkEnabled) {
            vm.skip(true);
            return;
        }
        _;
    }

    function testFork_CanonicalDependenciesPoolAndTwap() public whenFork {
        assertGt(USDT.code.length, 0, "USDT missing");
        assertGt(WBNB.code.length, 0, "WBNB missing");
        assertGt(FACTORY.code.length, 0, "factory missing");
        assertGt(POOL.code.length, 0, "pool missing");
        assertGt(NFPM.code.length, 0, "NFPM missing");
        assertGt(SWAP_ROUTER.code.length, 0, "router missing");
        assertGt(MASTERCHEF.code.length, 0, "MasterChef missing");

        IPancakeV3ForkPool pool = IPancakeV3ForkPool(POOL);
        assertEq(IPancakeV3Factory(FACTORY).getPool(USDT, WBNB, POOL_FEE), POOL, "factory/pool mismatch");
        assertEq(pool.token0(), USDT, "token0 mismatch");
        assertEq(pool.token1(), WBNB, "token1 mismatch");
        assertEq(pool.fee(), POOL_FEE, "fee mismatch");
        assertEq(pool.tickSpacing(), 1, "spacing mismatch");

        DeepYieldMain main = _deployMain(false);
        assertEq(address(main.baseToken()), USDT);
        assertEq(address(main.otherToken()), WBNB);
        assertEq(address(main.mainPool()), POOL);
        assertEq(address(main.swapRouterV3()), SWAP_ROUTER);
        assertEq(address(main.positionManager()), NFPM);
        assertEq(main.treasury(), treasury);
        assertFalse(main.masterchefEnabled());

        int24 referenceTick = main.twapTick();
        (, int24 spotTick,,,,,) = IPancakeV3Pool(POOL).slot0();
        uint256 deviation = _absoluteTickDifference(spotTick, referenceTick);
        emit log_named_int("spot tick", spotTick);
        emit log_named_int("30m TWAP tick", referenceTick);
        emit log_named_uint("spot/TWAP tick deviation", deviation);
        assertLe(deviation, 200, "fork state outside constructor execution corridor");

        uint256 oneWbnbInUsdt = main.getAmountInUSDT(1 ether);
        emit log_named_uint("TWAP quote: 1 WBNB in USDT raw units", oneWbnbInUsdt);
        assertGt(oneWbnbInUsdt, 100 ether, "TWAP quote implausibly low");
        assertLt(oneWbnbInUsdt, 10_000 ether, "TWAP quote implausibly high");
    }

    function testFork_LiveRouterSwapHonorsTwapFloorAndObservedDeltas() public whenFork {
        DeepYieldMain main = _deployMain(false);
        uint256 amountIn = 0.05 ether;
        deal(WBNB, address(main), amountIn);

        uint256 fairOut = main.getAmountInUSDT(amountIn);
        uint256 minimumOut = _minimum(fairOut);
        (, int24 spotTick,,,,,) = IPancakeV3Pool(POOL).slot0();
        uint160 priceLimit = TickMath.getSqrtRatioAtTick(spotTick + 400);
        uint256 usdtBefore = IERC20(USDT).balanceOf(address(main));

        uint256 amountOut = main.swapTokenToBaseToken(
            IDeepYield.SwapToBaseParams({
                amountOutMinimum: minimumOut, sqrtPriceLimitX96: priceLimit, deadline: block.timestamp + 5 minutes
            })
        );

        uint256 observed = IERC20(USDT).balanceOf(address(main)) - usdtBefore;
        emit log_named_uint("live WBNB->USDT output", amountOut);
        assertEq(observed, amountOut, "router return/output delta mismatch");
        assertGe(amountOut, minimumOut, "on-chain TWAP floor violated");
        assertEq(IERC20(WBNB).balanceOf(address(main)), 0, "input not fully spent");
        assertEq(IERC20(WBNB).allowance(address(main), SWAP_ROUTER), 0, "router allowance not cleared");
    }

    function testFork_RealNfpmMintAndClose_NoFarmMode() public whenFork {
        DeepYieldMain main = _deployMain(false);
        (uint256 tokenId,,) = _mintBalancedPosition(main);

        assertEq(IERC721(NFPM).ownerOf(tokenId), address(main), "NFPM owner mismatch");
        assertEq(main.positionOwners(tokenId), treasury, "beneficiary witness mismatch");

        (uint256 min0, uint256 min1) = _closeMinimums(main, tokenId);
        main.closePositionV2(
            IDeepYield.CloseParams({
                tokenId: tokenId, amount0Min: min0, amount1Min: min1, deadline: block.timestamp + 5 minutes
            })
        );

        assertEq(main.positionOwners(tokenId), address(0), "position witness not cleared");
        assertGt(IERC20(USDT).balanceOf(address(main)) + IERC20(WBNB).balanceOf(address(main)), 0, "no assets returned");
        vm.expectRevert();
        IERC721(NFPM).ownerOf(tokenId);
    }

    function testFork_RealMasterChefMintAndClose() public whenFork {
        DeepYieldMain main = _deployMain(true);
        (uint256 tokenId,,) = _mintBalancedPosition(main);

        assertEq(IERC721(NFPM).ownerOf(tokenId), MASTERCHEF, "position not farmed");
        assertEq(main.positionOwners(tokenId), treasury, "beneficiary witness mismatch");

        (uint256 min0, uint256 min1) = _closeMinimums(main, tokenId);
        main.closePositionV3(
            IDeepYield.CloseParams({
                tokenId: tokenId, amount0Min: min0, amount1Min: min1, deadline: block.timestamp + 5 minutes
            })
        );

        assertEq(main.positionOwners(tokenId), address(0), "position witness not cleared");
        assertGt(IERC20(USDT).balanceOf(address(main)) + IERC20(WBNB).balanceOf(address(main)), 0, "no assets returned");
        vm.expectRevert();
        IERC721(NFPM).ownerOf(tokenId);
    }

    function testFork_ControllerCannotBeUsedByUnprivilegedCaller() public whenFork {
        DeepYieldMain main = _deployMain(false);
        DeepYieldController controller = new DeepYieldController(address(this), treasury);
        main.transferOwnership(address(controller));
        controller.acceptOwnershipInManagedContract(address(main));

        vm.prank(attacker);
        vm.expectRevert();
        controller.swapTokenToBaseToken(
            address(main),
            IDeepYield.SwapToBaseParams({
                amountOutMinimum: 1, sqrtPriceLimitX96: 1, deadline: block.timestamp + 5 minutes
            })
        );
    }

    function _deployMain(bool enableMasterchef) internal returns (DeepYieldMain main) {
        main = new DeepYieldMain(
            IERC20(USDT),
            IPancakeV3Pool(POOL),
            IPancakeV3Factory(FACTORY),
            INonfungiblePositionManager(NFPM),
            ISwapRouter(SWAP_ROUTER),
            IMasterchefV3(MASTERCHEF),
            enableMasterchef,
            treasury,
            30 minutes,
            200,
            MAX_EXECUTION_LOSS_BPS
        );
    }

    function _mintBalancedPosition(DeepYieldMain main)
        internal
        returns (uint256 tokenId, uint256 amount0, uint256 amount1)
    {
        uint256 baseAmount = 100 ether;
        uint256 otherAmount = main.getAmountInToken(baseAmount);
        deal(USDT, address(main), baseAmount);
        deal(WBNB, address(main), otherAmount);

        int24 spacing = IPancakeV3ForkPool(POOL).tickSpacing();
        int24 center = _floorToSpacing(main.twapTick(), spacing);
        (, int24 spotTick,,,,,) = IPancakeV3Pool(POOL).slot0();

        IDeepYield.CreatePositionParams memory params = IDeepYield.CreatePositionParams({
            token0: USDT,
            token1: WBNB,
            fee: POOL_FEE,
            tickLower: center - 1_000 * spacing,
            tickUpper: center + 1_000 * spacing,
            token0Percentage: 500_000,
            token1Percentage: 500_000,
            recipient: treasury,
            amount0Min: _minimum(baseAmount),
            amount1Min: _minimum(otherAmount),
            baseAmountInMaximum: 0,
            notBaseAmountInMaximum: 0,
            baseSqrtPriceLimitX96: TickMath.getSqrtRatioAtTick(spotTick - 400),
            notBaseSqrtPriceLimitX96: TickMath.getSqrtRatioAtTick(spotTick + 400),
            deadline: block.timestamp + 5 minutes
        });

        return main.createPosition(params);
    }

    function _closeMinimums(DeepYieldMain main, uint256 tokenId) internal view returns (uint256 min0, uint256 min1) {
        (,,,,, int24 tickLower, int24 tickUpper, uint128 liquidity,,,,) =
            INonfungiblePositionManager(NFPM).positions(tokenId);
        (uint256 expected0, uint256 expected1) =
            _amountsForLiquidity(main.twapSqrtPriceX96(), tickLower, tickUpper, liquidity);
        min0 = _minimum(expected0);
        min1 = _minimum(expected1);
    }

    function _amountsForLiquidity(uint160 sqrtPriceX96, int24 tickLower, int24 tickUpper, uint128 liquidity)
        internal
        pure
        returns (uint256 amount0, uint256 amount1)
    {
        uint160 sqrtLower = TickMath.getSqrtRatioAtTick(tickLower);
        uint160 sqrtUpper = TickMath.getSqrtRatioAtTick(tickUpper);
        if (sqrtPriceX96 <= sqrtLower) {
            amount0 = _amount0ForLiquidity(sqrtLower, sqrtUpper, liquidity);
        } else if (sqrtPriceX96 < sqrtUpper) {
            amount0 = _amount0ForLiquidity(sqrtPriceX96, sqrtUpper, liquidity);
            amount1 = Math.mulDiv(liquidity, uint256(sqrtPriceX96) - sqrtLower, Q96);
        } else {
            amount1 = Math.mulDiv(liquidity, uint256(sqrtUpper) - sqrtLower, Q96);
        }
    }

    function _amount0ForLiquidity(uint160 sqrtA, uint160 sqrtB, uint128 liquidity) internal pure returns (uint256) {
        uint256 intermediate = Math.mulDiv(uint256(liquidity) << 96, uint256(sqrtB) - sqrtA, sqrtB);
        return intermediate / sqrtA;
    }

    function _minimum(uint256 fairAmount) internal pure returns (uint256) {
        if (fairAmount == 0) return 0;
        return Math.mulDiv(fairAmount, BPS - MAX_EXECUTION_LOSS_BPS, BPS, Math.Rounding.Ceil);
    }

    function _floorToSpacing(int24 tick, int24 spacing) internal pure returns (int24) {
        int24 compressed = tick / spacing;
        if (tick < 0 && tick % spacing != 0) compressed--;
        return compressed * spacing;
    }

    function _absoluteTickDifference(int24 a, int24 b) internal pure returns (uint256) {
        int256 signedDifference = int256(a) - int256(b);
        return SafeCast.toUint256(signedDifference >= 0 ? signedDifference : -signedDifference);
    }
}
