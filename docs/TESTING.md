# Verification

Run the Android build script for JVM tests and lint. Run `sh scripts/test-swift.sh` with Swift installed for the portable geometry and gesture checks. Install Python dependencies with `python -m pip install -r tests/requirements.txt`, then run `python tests/verify.py` with both builds in releases/.

The Python checks compare marker codes to OpenCV, recover corners in a synthetic perspective image, validate the JSON fixture and inspect the APK, IPA and Xcode references. They do not execute Vision on an iPhone.

## Physical trials

1. Record the firmware, projection dimensions, lighting, mount position and settings. Touch each green target once. Press Right to record a missed touch. OK toggles regional errors. Down clears the trail.
2. Press Left to start a negative trial. Hover, stop just short of the wall or move parallel to it. Press Left again to end the interval.
3. Approach, touch, hold for two seconds, slide and withdraw. Expect one increment and an uninterrupted trail. Repeat with fast, slow and silent taps. Record duplicates separately.
4. Test corners, partial occlusion, people walking by, reflections, changing projected content and ambient sound. Compare audio assistance on and off.
5. Disconnect the network during a drag and move the mount in a separate trial. Check cancellation, reconnect behavior and recalibration.

Measure contact recall against independently counted physical touches. Divide negative intervals with an activation by all negative intervals for the false positive rate. Report positioning error only for detected touches. Measure end-to-end delay independently of network RTT. Targets of 30–60 fps, under 80 ms, under 10 mm mean error, over 95% detection and under 1% false positives are unverified.
