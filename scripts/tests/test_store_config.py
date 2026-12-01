"""Tests for the local StoreKit configuration and the no-unlock-flag source scan (UA-F08 T-U08-009, T-U08-014;
SC-U08-001, SC-U08-005; research R6, R7).

`Apps/VisualCore/Resources/Store.storekit` must offer exactly one product: the non-consumable
`dev.visualcore.VisualCore.premium` at 1.99, with no subscription of any kind and no synced application id (the
playbook's StoreKit lesson). `problems(config)` names every departure; the four mutation tests show each failing
case. The source scan proves that nothing in the store module or the app writes an entitlement, premium, unlock or
purchase value into the defaults, a file or the keychain: the store itself is the only record of ownership.

`STORE_CONFIG_PATH` may point the configuration tests at another file (for drafting); it defaults to the repo's.
"""
import copy
import json
import os
import re
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DEFAULT_CONFIG = REPO / "Apps" / "VisualCore" / "Resources" / "Store.storekit"
STORE_CONFIG = Path(os.environ.get("STORE_CONFIG_PATH") or DEFAULT_CONFIG)

PRODUCT_ID = "dev.visualcore.VisualCore.premium"
DISPLAY_PRICE = "1.99"
# Keys Xcode adds when a configuration is synced with App Store Connect; a local file must carry none of them.
SYNCED_KEYS = ("_applicationInternalID", "_developerTeamID", "_lastSynchronizedDate")

SCAN_ROOTS = (
    REPO / "Packages" / "VisualCoreRendering" / "Sources" / "VisualCoreStore",
    REPO / "Apps" / "VisualCore" / "App",
)
WRITER = re.compile(r"UserDefaults|AppStorage|SecItemAdd|write\(to:|createFile")
SUBJECT = re.compile(r"entitle|premium|unlock|purchase", re.IGNORECASE)
COMMENT = re.compile(r"^\s*(//|/\*|\*)")


def all_keys(value):
    """Every dictionary key anywhere in `value`, depth first."""
    if isinstance(value, dict):
        for key, item in value.items():
            yield key
            yield from all_keys(item)
    elif isinstance(value, list):
        for item in value:
            yield from all_keys(item)


def problems(config):
    """The ways `config` departs from the one allowed store configuration, as sentences; empty when it is right."""
    found = []
    products = config.get("products")
    if not isinstance(products, list):
        found.append("products is missing or not a list")
        products = []
    if len(products) != 1:
        found.append(f"expected exactly 1 product, found {len(products)}")
    for product in products:
        pid = product.get("productID")
        if product.get("type") != "NonConsumable":
            found.append(f"product {pid} has type {product.get('type')}, expected NonConsumable")
        if pid != PRODUCT_ID:
            found.append(f"product id {pid}, expected {PRODUCT_ID}")
        if product.get("displayPrice") != DISPLAY_PRICE:
            found.append(f"product {pid} has price {product.get('displayPrice')}, expected {DISPLAY_PRICE}")
    if config.get("subscriptionGroups"):
        found.append(f"{len(config['subscriptionGroups'])} subscription group(s), expected none")
    if config.get("nonRenewingSubscriptions"):
        found.append(f"{len(config['nonRenewingSubscriptions'])} non-renewing subscription(s), expected none")
    for key in sorted(set(all_keys(config)) & set(SYNCED_KEYS)):
        found.append(f"synced key {key} present")
    return found


def scan_text(text):
    """The 1-based numbers and texts of the lines of `text` that write an entitlement-like value. Comments are
    skipped: they describe, they do not store."""
    return [(number, line.strip()) for number, line in enumerate(text.splitlines(), 1)
            if not COMMENT.match(line) and WRITER.search(line) and SUBJECT.search(line)]


def scan_tree(roots):
    """Findings `path:line: text` in the Swift files below every root that exists."""
    findings = []
    for root in roots:
        if not root.is_dir():
            continue
        for path in sorted(root.rglob("*.swift")):
            for number, line in scan_text(path.read_text(encoding="utf-8")):
                findings.append(f"{path.relative_to(REPO)}:{number}: {line}")
    return findings


class StoreConfigTests(unittest.TestCase):
    def setUp(self):
        self.config = json.loads(STORE_CONFIG.read_text(encoding="utf-8"))

    def test_the_configuration_has_one_non_consumable_premium_product(self):
        self.assertEqual(problems(self.config), [])
        products = self.config["products"]
        self.assertEqual(len(products), 1)
        self.assertEqual(products[0]["type"], "NonConsumable")
        self.assertEqual(products[0]["productID"], PRODUCT_ID)
        self.assertEqual(products[0]["displayPrice"], DISPLAY_PRICE)
        self.assertIs(products[0]["familyShareable"], False)
        self.assertEqual(self.config["subscriptionGroups"], [])
        self.assertEqual(self.config["nonRenewingSubscriptions"], [])
        self.assertNotIn("_applicationInternalID", set(all_keys(self.config)))
        self.assertNotIn("_applicationInternalID", STORE_CONFIG.read_text(encoding="utf-8"))

    def test_a_second_product_is_caught(self):
        config = copy.deepcopy(self.config)
        extra = copy.deepcopy(config["products"][0])
        extra["productID"] = PRODUCT_ID + ".second"
        config["products"].append(extra)
        found = problems(config)
        self.assertIn("expected exactly 1 product, found 2", found)

    def test_a_subscription_group_is_caught(self):
        config = copy.deepcopy(self.config)
        config["subscriptionGroups"] = [{"id": "1", "name": "Monthly", "subscriptions": []}]
        self.assertIn("1 subscription group(s), expected none", problems(config))

    def test_a_consumable_is_caught(self):
        config = copy.deepcopy(self.config)
        config["products"][0]["type"] = "Consumable"
        self.assertIn(f"product {PRODUCT_ID} has type Consumable, expected NonConsumable", problems(config))

    def test_a_synced_application_id_is_caught(self):
        config = copy.deepcopy(self.config)
        config["settings"]["_applicationInternalID"] = "1234567890"
        self.assertIn("synced key _applicationInternalID present", problems(config))

    def test_a_non_renewing_subscription_is_caught(self):
        config = copy.deepcopy(self.config)
        config["nonRenewingSubscriptions"] = [{"productID": PRODUCT_ID + ".season"}]
        self.assertIn("1 non-renewing subscription(s), expected none", problems(config))


class UnlockFlagScanTests(unittest.TestCase):
    def test_no_source_stores_an_entitlement(self):
        self.assertEqual(scan_tree(SCAN_ROOTS), [])

    def test_the_scanner_finds_stored_unlock_flags(self):
        positives = [
            'UserDefaults.standard.set(true, forKey: "premiumUnlocked")',
            '@AppStorage("isEntitled") private var entitled = false',
            'try data.write(to: home.appendingPathComponent("purchase.json"))',
            "SecItemAdd([kSecAttrAccount: \"unlock\"] as CFDictionary, nil)",
            'FileManager.default.createFile(atPath: premiumPath, contents: nil)',
            '    defaults = UserDefaults(suiteName: "Entitlement")',
        ]
        for line in positives:
            with self.subTest(line=line):
                self.assertEqual(len(scan_text(line)), 1)

    def test_the_scanner_ignores_unrelated_writes_and_comments(self):
        negatives = [
            'UserDefaults.standard.set(data, forKey: "vc.shell.preferences")',
            "let premium = try await client.currentEntitlement()",
            'try state.write(to: url, options: .atomic)',
            "/// Ownership is never kept in UserDefaults: premium comes from the store alone.",
            "// write(to:) is not used for the entitlement",
            " * SecItemAdd is never called for a purchase.",
        ]
        for line in negatives:
            with self.subTest(line=line):
                self.assertEqual(scan_text(line), [])

    def test_line_numbers_are_reported(self):
        text = "import Foundation\n\nUserDefaults.standard.set(true, forKey: \"unlock\")\n"
        self.assertEqual(scan_text(text), [(3, 'UserDefaults.standard.set(true, forKey: "unlock")')])


if __name__ == "__main__":
    unittest.main()
