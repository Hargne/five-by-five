<p align="center">
  <img src="resources/drawables/launcher_icon.svg" width="100px" height="100px" alt="FiveByFive Logo" />
  
  <h2 align="center">FiveByFive Garmin Connect IQ App</h3>

  <p align="center">
    <small align="center">
      A Garmin Connect IQ app for tracking 5x5 strength training workouts,
      <br />
      inspired by popular barbell programs like StrongLifts.
    </small>
    <br />
    <h3 align="center">🏋️</h2>
  </p>
</p>

---

### Prerequisites

- Garmin Connect IQ SDK installed
- `monkeyc` and `monkeydo` available in your PATH (or use full paths)
- A valid developer key (developer_key.der)
- (Optional) A physical Garmin device for installation

### Build

From the project root:

```bash
monkeyc -f monkey.jungle \
  -d <device-id> \
  -o bin/FiveByFive.prg \
  -y /path/to/developer_key.der
```

This generates the compiled app in the bin/ directory. Always pass `-d`: without it, device-specific resources (such as `resources-fenix8/`) are left out.

### Build Connect IQ Submission Package (.iq)

Use the helper script to generate a submission-ready `.iq` package:

```bash
scripts/build-iq-package.sh -s "/path/to/connectiq-sdk"
```

You can also set the SDK path via environment variable:

```bash
CONNECTIQ_SDK_HOME="/path/to/connectiq-sdk" scripts/build-iq-package.sh
```

Optional flags:

- `-k /path/to/key.der` to override signing key (default: `~/.ciq/developer_key.der`)
- `-o /path/to/output.iq` to override output path (default: `bin/FiveByFive.iq`)

### Running in Simulator

#### 1. Start the Simulator

If the SDK tools are in your PATH:

```bash
simulator
```

Otherwise, run the `simulator` binary from your Connect IQ SDK installation directory.

#### 2. Deploy to Simulator

In a separate terminal

```bash
monkeydo bin/FiveByFive.prg <device-id>
```

Replace `<device-id>` with your target device (for example: `fr245`).

### Dev Loop: Watch, Rebuild, and Redeploy

For a smoother local development loop, start the simulator once:

```bash
simulator
```

Then run the watcher in another terminal:

```bash
scripts/dev-sim.sh -d fr245
```

The watcher builds `bin/FiveByFive.prg`, deploys it with `monkeydo`, and repeats whenever files in `source/`, `resources/` (including device folders like `resources-fenix8/`), `manifest.xml`, or `monkey.jungle` change.

You can also configure it with environment variables:

```bash
CONNECTIQ_DEVICE_ID=fr245 \
CONNECTIQ_KEY_PATH="$HOME/.ciq/developer_key.der" \
CONNECTIQ_SDK_HOME="/path/to/connectiq-sdk" \
scripts/dev-sim.sh
```

### Install on a Physical Device

1. Connect your Garmin device via USB.
2. Locate the mounted Garmin drive.
3. Copy the compiled .prg file to: `GARMIN/APPS/`

Example:

```bash
cp bin/FiveByFive.prg /Volumes/GARMIN/GARMIN/APPS/
```

4. Safely eject the device.
