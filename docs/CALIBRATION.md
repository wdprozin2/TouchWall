# Calibration

Finish focus, zoom, overscan and keystone adjustments first. Fix the phone on a stable support with the entire image in view. Leave room around the border. A moderate side angle can help keep the fingertip visible.

## Projection and wall

Choose Calibrate on the iPhone. The Receiver displays IDs 0 through 3 clockwise from the upper left and ID 4 at the center. Each marker occupies 18% of the shorter side and is inset by one quarter of its own width. The detector reads the 6 × 6 grid including the border, tests four rotations, refines corners and fits a homography with RANSAC. It uses the real marker margins to estimate the outer boundary.

If detection fails, select Manual and tap the actual projection corners in order from top left, top right, bottom right to bottom left. Manual calibration lacks the independent center check.

Clear the wall for 12 depth frames. The app samples a 21 × 15 grid, takes temporal medians, rejects outliers and fits a plane. The reference stays fixed during interaction. Recalibrate after moving the projector or changing zoom, even if the camera has not moved.

## Finger

Start about 8 cm away. Touch the target center and hold for one second. Press OK on the remote with the other hand while maintaining contact. Pull back at least 6 cm while keeping the finger visible. Repeat for nine targets. The app interpolates position offsets and apparent fingertip thickness across the grid.

Four local profile slots are available. Optional reuse checks the corners, wall distance and first target again. Initial thresholds are 5 mm of compensated tolerance, 16 mm for release and 55 ms of confirmation. These are experimental settings. Validate them against no-contact trials.

For two-hand pinch, keep the index fingers horizontally separated and visible until both lift. The Receiver gets the start and end points after release.
