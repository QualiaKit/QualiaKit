import unittest

import reference_inference as contract


class InventoryTests(unittest.TestCase):
    def test_inventory_covers_current_verification_inputs(self):
        contract.validate_integrity_inventory()
        self.assertEqual(contract.read_json(contract.CHECKSUMS_PATH), contract.checksum_inventory())

    def test_relocated_evidence_matches_the_published_snapshot(self):
        contract.validate_fixture_index()
        manifest = contract.validate_manifest()
        contract.validate_current_contract_instance(manifest)
        self.assertEqual(manifest["fixture"]["directory"], str(contract.GOLDEN_DIRECTORY.relative_to(contract.ROOT)))
        report = contract.read_json(contract.RUN_REPORT_PATH)
        self.assertEqual(report["checksums"]["manifestSha256"], contract.sha256_file(contract.MANIFEST_SNAPSHOT_PATH))
        self.assertEqual(manifest["fixture"]["corpusSha256"], contract.sha256_file(contract.CORPUS_PATH))
        self.assertEqual(manifest["fixture"]["corpusSha256"], contract.CORPUS_SHA256)
