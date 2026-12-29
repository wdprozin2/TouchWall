# Local protocol v1

Android advertises _touchwall._tcp and accepts WSS on TCP port 9443. Bonjour reports visible receivers. The QR code or manual entry supplies the actual address and certificate fingerprint.

Every JSON object includes protocolVersion 1, type, a monotonically increasing sequence per sender and timestamp in Unix milliseconds. See the [schema](../shared/schemas/event.json) and [example](../shared/fixtures/down.json).

| Messages | Purpose |
|---|---|
| HELLO, AUTH, AUTH_RESULT | Challenge, token submission and local approval with rotating resume ticket |
| CAPABILITIES, DEVICE_INFO | Display dimensions, processing rate and plane coverage |
| PING, PONG | Timestamp echo and estimated round-trip time |
| CALIBRATION_START, CALIBRATION_DATA, CALIBRATION_COMPLETE | Display the reference, exchange target index 0–8 and enter the lab with estimated wall dimensions |
| TOUCH_DOWN, TOUCH_MOVE, TOUCH_UP, TOUCH_CANCEL | Single-contact lifecycle with normalized coordinates, confidence and distance |
| GESTURE | HOME, BACK, RECENTS or a two-path PINCH with duration |
| PAUSE, RESUME, DISCONNECT | Suspend, resume or revoke the current session |

The Receiver estimates clock offset from the midpoint of a ping exchange. Events more than 250 ms late or 150 ms ahead cancel the active series. Network RTT does not measure physical response time. The client attempts up to three reconnects. The server accepts the last ticket for 30 seconds after losing the connection. External control must be reactivated.

SETTINGS and ERROR are reserved. Settings currently remain local.
