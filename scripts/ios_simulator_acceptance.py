#!/usr/bin/env python3
"""Run mobile UI acceptance on an isolated iPhone simulator, then delete it."""
import json
import subprocess
import time

START = time.monotonic()


def log(message):
    print(f'[acceptance +{int(time.monotonic() - START)}s] {message}', flush=True)


def boot(simulator):
    # simctl can wait forever on a wedged CoreSimulator; never let a boot eat
    # the job's time limit, which would cancel the job and lose its log.
    log('booting the simulator')
    subprocess.run(['xcrun', 'simctl', 'boot', simulator], check=True, timeout=5 * 60)
    subprocess.run(['xcrun', 'simctl', 'bootstatus', simulator, '-b'], check=True, timeout=10 * 60)
    log('simulator booted')


def main():
    data = json.loads(subprocess.check_output(['xcrun', 'simctl', 'list', 'devices', 'available', '-j']))
    candidates = [(runtime, device) for runtime, devices in data['devices'].items()
                  if '.iOS-' in runtime for device in devices
                  if device.get('isAvailable') and 'iPhone' in device['name']]
    if not candidates:
        raise RuntimeError('Install an iOS Simulator runtime and iPhone device type first')
    runtime, device = candidates[0]
    # Build before any simulator is booted. On the xcode-27 image the build
    # twice hung with a booted iOS 27 simulator, which then would not even
    # shut down; the test run below then only rebuilds incrementally, and a
    # hang in the build itself shows up here, in its own step of the log.
    log('building the simulator app')
    subprocess.run(['flutter', 'build', 'ios', '--simulator', '--debug', '--no-codesign',
                    '--target', 'integration_test/app_test.dart'], check=True, timeout=30 * 60)
    log('simulator app built')
    simulator = subprocess.check_output(['xcrun', 'simctl', 'create', 'CrisperPlayer acceptance',
        device['deviceTypeIdentifier'], runtime], text=True).strip()
    log(f'created {simulator} ({device["name"]}, {runtime})')
    try:
        boot(simulator)
        # One run for all three: each separate run would build the app again.
        command = ['flutter', 'test', 'integration_test/app_test.dart',
                   'integration_test/browser_upload_test.dart',
                   'integration_test/live_rewind_test.dart', '-d', simulator]
        # On GitHub's runners the first launch on a fresh simulator now and
        # then never starts the tests. Give it 25 minutes, then restart the
        # simulator and try once more.
        try:
            log('running the integration tests')
            subprocess.run(command, check=True, timeout=25 * 60)
        except subprocess.TimeoutExpired:
            log('the tests did not finish in 25 minutes; restarting the simulator')
            subprocess.run(['xcrun', 'simctl', 'shutdown', simulator], capture_output=True, timeout=5 * 60)
            boot(simulator)
            subprocess.run(command, check=True, timeout=25 * 60)
        log('integration tests passed')
    finally:
        subprocess.run(['xcrun', 'simctl', 'shutdown', simulator], capture_output=True, timeout=5 * 60)
        subprocess.run(['xcrun', 'simctl', 'delete', simulator], check=True, timeout=5 * 60)


if __name__ == '__main__':
    main()
