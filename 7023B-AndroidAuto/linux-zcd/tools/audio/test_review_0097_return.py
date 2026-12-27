import unittest

from review_0097_return import review, review_capture


MENU = "PLAYER exit rc=0\ntap heard x=538 y=203 hit=notheard step=FUNCTIONAL UNMUTED\n"
WATCH = """PCM SNAP start_ms=123 state=closed hw_ptr=-1 owner=-1
FIRST RUNNING ms=849 hw_ptr=292 owner=239 DAC_DPC=read OM_DACA=read ADC_MIXER=read
REGISTER first-running DAC_DPC=0x8002B000 OM_DACA=0xCCE68614 ADC_MIXER=0x03034004
PCM WATCH samples=299 running=150 first_hw=292 max_hw=36000 advanced=1 stalled=0 xrun=0 closed_after=1
PCM POINTERS max_appl=48000 last_appl=48000 last_hw=36000 queued_at_sample=12000 regression=0 drain=unknown
GAIN experiment=disabled registers_written=0
"""


class ReturnTest(unittest.TestCase):
    def test_separate_observers_and_reject_permuted_pids(self):
        commands = "PLAY READY wait pid=239 bound_ms=600\nPLAY READY wait pid=400 bound_ms=600"
        second = WATCH.replace("owner=239", "owner=400").replace("regression=0", "regression=1")
        result = review_capture(MENU*2, commands, WATCH+second, "400")
        runs = result["observer_runs"]
        self.assertEqual([r["owner"] for r in runs], ["239", "400"])
        self.assertEqual(runs[1]["pcm"], "REVIEW_COUNTERS_OR_XRUN")
        self.assertEqual(runs[1]["total_frames_accepted"], "UNKNOWN")
        self.assertEqual(runs[0]["hearing_taps"], [])
        self.assertNotIn("observer_runs", review_capture(MENU*2, commands, second+WATCH, "400"))
        self.assertNotIn("observer_runs", review_capture(MENU*2, commands, WATCH+second, "239"))

    def test_progress_and_silence_are_independent(self):
        result = review(MENU, "error playing sample\n", WATCH, "239")
        self.assertEqual(result["pcm"], "RUNNING_PROGRESS")
        self.assertEqual(result["hearing_taps"], ["notheard"])
        self.assertEqual(result["player_errors"], ["error playing sample"])
        self.assertEqual(result["observed_running_span_ms"], 743.92)
        self.assertEqual(result["drain"], "UNKNOWN")
        self.assertEqual(result["amplifier_enable"], "UNKNOWN")

    def test_no_join_across_runs(self):
        self.assertEqual(review(MENU, "", WATCH * 2, "239")["pcm"], "AMBIGUOUS_RUNS")
        self.assertEqual(review(MENU * 2, "", WATCH, "239")["pcm"], "AMBIGUOUS_RUNS")

    def test_wrong_owner_and_missing_capture(self):
        self.assertEqual(review(MENU, "", WATCH, "240")["pcm"], "NO_MATCHING_OWNER")
        self.assertEqual(review(MENU, "", "", "239")["pcm"], "NO_NATIVE_CAPTURE")

    def test_missing_or_invalid_data(self):
        for old, new in [("xrun=0", "xrun=1"), ("regression=0", "regression=1"),
                         ("last_hw=36000", "last_hw=51000"), ("max_appl=48000", "max_appl=?")]:
            self.assertNotEqual(review(MENU, "", WATCH.replace(old, new), "239")["pcm"],
                                "RUNNING_PROGRESS")

    def test_closed_with_one_pointer(self):
        data = WATCH.replace("36000", "292").replace("advanced=1", "advanced=0")
        self.assertEqual(review(MENU, "", data, "239")["pcm"], "NO_CONFIRMED_ADVANCE")


if __name__ == "__main__":
    unittest.main()

