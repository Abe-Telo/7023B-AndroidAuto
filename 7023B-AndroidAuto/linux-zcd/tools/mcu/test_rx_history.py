import unittest
from review_rx_history import review


class HistoryTest(unittest.TestCase):
    # Saved 0096 prefix. No hardware or personal payloads.
    prefix = bytes.fromhex("55aa05130001010000e6 55aa081207e4010500031237a9 "
                           "55aa0233060bba 55aa0234010bbe 55aa05130001be000029")

    def test_first_and_short_predecessor(self):
        result = review(self.prefix)
        self.assertEqual(result["matching_predecessors"], {"34/len2": 1})
        self.assertEqual(result["untestable_13"], 1)
        self.assertEqual(result["candidate_33_mm_ss"], {"6:11": 1})

    def test_payload_and_mismatch(self):
        clock = self.prefix[10:23]
        result = review(clock + self.prefix[:10] + clock + self.prefix[-10:])
        self.assertEqual(result["matching_predecessors"], {"12/len8": 1})
        self.assertEqual(result["mismatching_predecessors"], {"12/len8": 1})

    def test_no_false_adjacency(self):
        for invalid in (b"", self.prefix[:-1], self.prefix + b"x" + self.prefix,
                        self.prefix[:-1] + b"\x00"):
            with self.assertRaises(ValueError):
                review(invalid)
