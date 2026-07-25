// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";

import {HeirloomVault} from "../src/HeirloomVault.sol";
import {HeirloomTypes as T} from "../src/HeirloomTypes.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

/// @title DeployAgentVault
/// @notice Dedicated deploy for the SHOULD-10 agent-treasury recipe (docs §
///         "Agent-treasury proof"). It is the EXISTING `HeirloomVault` with no
///         change — deployed with a different configuration:
///           - `owner`    = an agent wallet
///           - the operator is the SINGLE, terminal beneficiary (funds return to
///             it when the agent goes silent), the sole 1-of-1 recovery guardian,
///             and the care guardian
///           - an agent-scale (short) ladder
///
///         Why a separate script: `DeployHeirloom.s.sol` hardcodes exactly three
///         beneficiaries (`new T.Beneficiary[](3)`) and cannot express a
///         single-beneficiary vault. This script exists purely so the agent
///         config is reproducible without hand-encoding `InitParams`. The
///         human-heir script and its `HEIRLOOM_HEIR_*` env interface are left
///         completely untouched.
///
/// @dev UNAUDITED TESTNET CODE — do not use with real funds. Env vars are
///      namespaced `HEIRLOOM_AGENT_*` so they can never be confused with the
///      human-heir `HEIRLOOM_HEIR_*` / `HEIRLOOM_*` interface.
///
///      Arc: the deployer key comes from `PRIVATE_KEY`, never written to disk.
///      USDC is 6dp on Arc's ERC-20 surface; the preflight reads `decimals()`
///      and aborts unless it is 6.
contract DeployAgentVault is Script {
    uint256 internal constant ARC_TESTNET_CHAIN_ID = 5042002;

    /// @notice Nominal care category. An agent treasury does not use care mode,
    ///         but the constructor requires a valid, non-empty config.
    bytes32 internal constant CARE_CATEGORY = keccak256("BILLS");

    function run() external returns (HeirloomVault vault) {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");

        HeirloomVault.InitParams memory p = _config();
        _preflight(p);

        // Logged for the reproduction record: this is exactly the ctor payload.
        console2.log("=== agent-vault InitParams (abi.encode) ===");
        console2.logBytes(abi.encode(p));

        vm.startBroadcast(deployerKey);
        vault = new HeirloomVault(p);
        vm.stopBroadcast();

        _report(vault, p);
    }

    /// @dev Every value comes from `HEIRLOOM_AGENT_*` env vars. No chain access
    ///      here, so this builds the same struct in a dry run as in a broadcast.
    function _config() internal view returns (HeirloomVault.InitParams memory p) {
        address agent = vm.envAddress("HEIRLOOM_AGENT_OWNER");
        address operator = vm.envAddress("HEIRLOOM_AGENT_OPERATOR");

        // The operator is the sole terminal beneficiary — window 0, never expires.
        T.Beneficiary[] memory beneficiaries = new T.Beneficiary[](1);
        beneficiaries[0] = T.Beneficiary({payee: operator, window: 0});

        // Operator is the single 1-of-1 recovery guardian, so it can rotate
        // control if the agent key is lost or rotated.
        address[] memory guardians = new address[](1);
        guardians[0] = operator;

        // Care config: required by the constructor but not the point of an agent
        // vault. One nominal category, the operator as the only approved payee.
        bytes32[] memory categories = new bytes32[](1);
        categories[0] = CARE_CATEGORY;
        uint128[] memory caps = new uint128[](1);
        caps[0] = uint128(vm.envUint("HEIRLOOM_AGENT_CARE_CAP"));
        address[][] memory payees = new address[][](1);
        payees[0] = new address[](1);
        payees[0][0] = operator;

        p = HeirloomVault.InitParams({
            owner: agent,
            asset: vm.envAddress("HEIRLOOM_AGENT_USDC"),
            ladder: T.LadderConfig({
                nagAfter: uint32(vm.envUint("HEIRLOOM_AGENT_NAG")),
                guardianAlertAfter: uint32(vm.envUint("HEIRLOOM_AGENT_ALERT")),
                careModeAfter: uint32(vm.envUint("HEIRLOOM_AGENT_CARE")),
                claimableAfter: uint32(vm.envUint("HEIRLOOM_AGENT_CLAIMABLE"))
            }),
            guardians: guardians,
            threshold: 1,
            beneficiaries: beneficiaries,
            careGuardian: operator,
            careMonthlyCap: uint128(vm.envUint("HEIRLOOM_AGENT_CARE_CAP")),
            carePeriod: uint32(vm.envUint("HEIRLOOM_AGENT_CARE_PERIOD")),
            careCategories: categories,
            careCategoryCaps: caps,
            careCategoryPayees: payees
        });
    }

    /// @dev Fail before spending gas, not after.
    function _preflight(HeirloomVault.InitParams memory p) internal view {
        if (block.chainid != ARC_TESTNET_CHAIN_ID) {
            console2.log("WARNING: chain id is not Arc testnet (5042002). Got:", block.chainid);
        }
        // Arc USDC is 6dp and every cap is denominated in 6dp.
        require(IERC20Metadata(p.asset).decimals() == 6, "HEIRLOOM_AGENT_USDC must expose 6 decimals (Arc USDC)");
        require(p.owner != address(0), "agent owner is zero");
        require(p.beneficiaries.length == 1, "agent vault must have exactly one beneficiary");
        require(p.beneficiaries[0].payee != address(0), "operator beneficiary is zero");

        // An agent-scale ladder should still be long enough that a transient
        // outage does not look like a dead agent. This is a soft nudge, not a
        // hard rule — see the honest-limits note in docs/addresses.md.
        if (p.ladder.claimableAfter < 1 hours) {
            console2.log("*** SHORT LADDER: claimable in under an hour -- DEMO-ONLY. A transient");
            console2.log("*** agent outage would look identical to a dead agent. Not for real use.");
        }
    }

    function _report(HeirloomVault vault, HeirloomVault.InitParams memory p) internal view {
        console2.log("=== Agent-treasury vault deployed (UNAUDITED TESTNET CODE) ===");
        console2.log("vault:         ", address(vault));
        console2.log("owner (agent): ", vault.owner());
        console2.log("operator:      ", p.beneficiaries[0].payee);
        console2.log("beneficiaries: ", vault.beneficiaryCount(), "(expect 1)");
        console2.log("ladder claimable (s):", p.ladder.claimableAfter);
        console2.log("Do NOT send real funds to this contract.");
    }
}
