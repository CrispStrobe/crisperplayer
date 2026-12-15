#!/usr/bin/env python3
"""Run mobile UI acceptance on an isolated iPhone simulator, then delete it."""
import json
import subprocess


def main():
    data = json.loads(subprocess.check_output(['xcrun', 'simctl', 'list', 'devices', 'available', '-j']))
    candidates = [(runtime, device) for runtime, devices in data['devices'].items()
                  if '.iOS-' in runtime for device in devices
                  if device.get('isAvailable') and 'iPhone' in device['name']]
    if not candidates:
        raise RuntimeError('Install an iOS Simulator runtime and iPhone device type first')
    runtime, device = candidates[0]
    simulator = subprocess.check_output(['xcrun', 'simctl', 'create', 'CrisperPlayer acceptance',
        device['deviceTypeIdentifier'], runtime], text=True).strip()
    try:
        subprocess.run(['xcrun', 'simctl', 'boot', simulator], check=True)
        subprocess.run(['xcrun', 'simctl', 'bootstatus', simulator, '-b'], check=True)
        # One run for all three: each separate run would build the app again.
        command = ['flutter', 'test', 'integration_test/app_test.dart',
                   'integration_test/browser_upload_test.dart',
                   'integration_test/live_rewind_test.dart', '-d', simulator]
        # On GitHub's runners the first launch on a fresh simulator now and
        # then never starts the tests. Give it 25 minutes, then restart the
        # simulator and try once more.
        try:
            subprocess.run(command, check=True, timeout=25 * 60)
        except subprocess.TimeoutExpired:
            print('The tests did not finish in 25 minutes; restarting the simulator', flush=True)
            subprocess.run(['xcrun', 'simctl', 'shutdown', simulator], capture_output=True)
            subprocess.run(['xcrun', 'simctl', 'boot', simulator], check=True)
            subprocess.run(['xcrun', 'simctl', 'bootstatus', simulator, '-b'], check=True)
            subprocess.run(command, check=True, timeout=25 * 60)
    finally:
        subprocess.run(['xcrun', 'simctl', 'shutdown', simulator], capture_output=True)
        subprocess.run(['xcrun', 'simctl', 'delete', simulator], check=True)


if __name__ == '__main__':
    main()
