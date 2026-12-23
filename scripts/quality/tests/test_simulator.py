import io
import json
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest import mock

from simulator import main, pick_device, runtime_version

IOS_18_5 = "com.apple.CoreSimulator.SimRuntime.iOS-18-5"
IOS_18_2 = "com.apple.CoreSimulator.SimRuntime.iOS-18-2"
IOS_17_0_1 = "com.apple.CoreSimulator.SimRuntime.iOS-17-0-1"
WATCH = "com.apple.CoreSimulator.SimRuntime.watchOS-11-5"


def listing():
    return {
        "devices": {
            IOS_18_2: [{"name": "iPhone 16", "udid": "OLD", "isAvailable": True}],
            IOS_18_5: [
                {"name": "iPhone 16", "udid": "NEW", "isAvailable": True},
                {"name": "iPhone 16 Pro Max", "udid": "PROMAX", "isAvailable": True},
            ],
            IOS_17_0_1: [{"name": "iPhone 16", "udid": "OLDEST", "isAvailable": True}],
            WATCH: [{"name": "iPhone 16", "udid": "WATCH", "isAvailable": True}],
        }
    }


class RuntimeVersionTests(unittest.TestCase):
    def test_reads_major_minor_and_patch(self):
        self.assertEqual(runtime_version(IOS_18_5), (18, 5))
        self.assertEqual(runtime_version(IOS_17_0_1), (17, 0, 1))

    def test_ignores_other_platforms(self):
        self.assertIsNone(runtime_version(WATCH))


class PickDeviceTests(unittest.TestCase):
    def test_picks_the_device_on_the_newest_ios_runtime(self):
        self.assertEqual(pick_device(listing(), "iPhone 16"), "NEW")

    def test_matches_the_whole_name(self):
        self.assertEqual(pick_device(listing(), "iPhone 16 Pro Max"), "PROMAX")

    def test_skips_unavailable_devices(self):
        data = listing()
        data["devices"][IOS_18_5][0]["isAvailable"] = False
        self.assertEqual(pick_device(data, "iPhone 16"), "OLD")

    def test_a_release_limits_the_runtimes(self):
        self.assertEqual(pick_device(listing(), "iPhone 16", (17,)), "OLDEST")
        self.assertEqual(pick_device(listing(), "iPhone 16", (18, 2)), "OLD")
        self.assertEqual(pick_device(listing(), "iPhone 16", (18,)), "NEW")

    def test_a_release_without_a_runtime_has_no_device(self):
        self.assertIsNone(pick_device(listing(), "iPhone 16", (1,)))
        self.assertIsNone(pick_device(listing(), "iPhone 16", (18, 4)))

    def test_unknown_name_has_no_device(self):
        self.assertIsNone(pick_device(listing(), "iPhone 3G"))
        self.assertIsNone(pick_device({}, "iPhone 16"))


class MainTests(unittest.TestCase):
    def run_main(self, args):
        out, err = io.StringIO(), io.StringIO()
        with (
            mock.patch("sys.stdin", io.StringIO(json.dumps(listing()))),
            redirect_stdout(out),
            redirect_stderr(err),
        ):
            code = main(args)
        return code, out.getvalue(), err.getvalue()

    def test_prints_the_udid(self):
        self.assertEqual(self.run_main(["iPhone 16"]), (0, "NEW\n", ""))

    def test_missing_device_fails(self):
        code, out, err = self.run_main(["iPhone 3G"])
        self.assertEqual((code, out), (1, ""))
        self.assertIn("iPhone 3G", err)

    def test_prints_the_udid_on_the_asked_release(self):
        self.assertEqual(self.run_main(["iPhone 16", "18.2"]), (0, "OLD\n", ""))

    def test_an_empty_release_means_the_newest(self):
        self.assertEqual(self.run_main(["iPhone 16", ""]), (0, "NEW\n", ""))

    def test_a_missing_release_fails_and_is_named(self):
        code, out, err = self.run_main(["iPhone 16", "16"])
        self.assertEqual((code, out), (1, ""))
        self.assertIn("on iOS 16", err)

    def test_wrong_arguments_show_the_usage(self):
        for args in ([], ["iPhone 16", "newest"], ["iPhone 16", "18.5.x"], ["iPhone 16", "18", "5"]):
            with self.subTest(args=args):
                code, _, err = self.run_main(args)
                self.assertEqual(code, 2)
                self.assertIn("usage", err)


if __name__ == "__main__":
    unittest.main()
