"""Host-only player model. No ALSA, device node, or hardware path."""
import unittest

HARDWARE_PATH_ENABLED = False


class PackagedPlayer:
    """Models the archived tinyplay loop. Not a device player."""

    def play(self, requested, write_results, wait_rc):
        accepted = 0
        error = False
        for frames, result in zip(requested, write_results):
            if result < 0:
                error = True
                break
            # Archived tinyplay ignores a short nonnegative return.
            accepted += frames
        # pcm_wait status is ignored. Close drops instead of draining.
        del wait_rc
        return {"accepted": accepted, "error_seen": error, "exit": 0, "drained": False}


class ProposedPlayer:
    """Host mock of a stricter player. Hardware use stays disabled."""

    def play(self, requested, write_results, wait_rc, consumed, bound):
        if HARDWARE_PATH_ENABLED:
            raise RuntimeError("hardware path is disabled")
        accepted = 0
        for frames, result in zip(requested, write_results):
            if result < 0 or result != frames:
                return {"accepted": accepted, "exit": 1, "drained": False}
            accepted += result
        if wait_rc <= 0:
            return {"accepted": accepted, "exit": 1, "drained": False}
        steps = 0
        while consumed < accepted and steps < bound:
            consumed += 1
            steps += 1
        drained = consumed >= accepted
        return {"accepted": accepted, "exit": 0 if drained else 1, "drained": drained}


class MockPlayerDrainTest(unittest.TestCase):
    def test_hardware_path_stays_disabled(self):
        self.assertFalse(HARDWARE_PATH_ENABLED)

    def test_packaged_player_accepts_short_write_and_ignores_wait(self):
        result = PackagedPlayer().play([1024, 896], [100, 896], wait_rc=0)
        self.assertEqual(result["accepted"], 1920)
        self.assertEqual(result["exit"], 0)
        self.assertFalse(result["drained"])

    def test_packaged_player_returns_zero_after_write_error(self):
        result = PackagedPlayer().play([1024], [-32], wait_rc=-1)
        self.assertTrue(result["error_seen"])
        self.assertEqual(result["exit"], 0)
        self.assertFalse(result["drained"])

    def test_proposed_player_rejects_short_write_and_wait_error(self):
        player = ProposedPlayer()
        short = player.play([1024], [100], wait_rc=1, consumed=0, bound=8)
        self.assertEqual(short["exit"], 1)
        wait = player.play([1024], [1024], wait_rc=0, consumed=1024, bound=8)
        self.assertEqual(wait["exit"], 1)
        self.assertFalse(wait["drained"])

    def test_proposed_player_bounds_drain(self):
        player = ProposedPlayer()
        done = player.play([4], [4], wait_rc=1, consumed=0, bound=4)
        self.assertTrue(done["drained"])
        stuck = player.play([4], [4], wait_rc=1, consumed=0, bound=2)
        self.assertFalse(stuck["drained"])
        self.assertEqual(stuck["exit"], 1)


if __name__ == "__main__":
    unittest.main()
