# STAT 332 Final Project: Matched Filtering for Heartbeat Detection

We detect heartbeats in ECG signals with added Gaussian noise using a matched filter, and measure how detection accuracy changes as noise increases.

The ECG data comes from the [MIT-BIH Arrhythmia Database](https://physionet.org/content/mitdb/1.0.0/) on PhysioNet.

For this project to work you will need: MATLAB statistics & machine learning toolbox(download from Matlab's add on window), and the WFDB toolbox (instructions below)

## 

The data is already in the `data/` folder. You only need to install the **WFDB Toolbox**, which provides the functions that read the data files (`rdsamp` and `rdann`).

### 1. Make a folder for the toolbox

Put it **outside** this repo and **outside** OneDrive (OneDrive syncing can break the toolbox). In MATLAB, run:

```matlab
mkdir C:\MATLAB\toolboxes
cd C:\MATLAB\toolboxes
```

not sure how this looks on a mac.

### 2. Install the toolbox

Copy and paste this into the MATLAB command window:

```matlab
[old_path] = which('rdsamp');
if ~isempty(old_path), rmpath(old_path(1:end-8)); end
wfdb_url = 'https://physionet.org/physiotools/matlab/wfdb-app-matlab/wfdb-app-toolbox-0-10-0.zip';
websave('wfdb-app-toolbox-0-10-0.zip', wfdb_url);
unzip('wfdb-app-toolbox-0-10-0.zip');
cd mcode
addpath(pwd); savepath
```

### 3. Check that it worked

Run `which rdsamp`. It should print a path ending in `mcode\rdsamp.m`.

Then `cd` into this repo's `data/` folder and run:

```matlab
[sig, Fs, tm] = rdsamp('100', 1, 3600);
[ann, anntype] = rdann('100', 'atr', [], 3600);
plot(tm, sig); hold on
plot(tm(ann), sig(ann), 'ro')
```

You should see about 10 seconds of ECG with a red circle on each heartbeat peak. If so, you're all set.



## Common issues

* **The toolbox only finds records in your current folder.** Load records by name ('100'), not 'mitdb/100'. The toolbox's built-in download link is outdated and gives a "Could not find record" error.
* **"Undefined function rdsamp"** means the toolbox isn't on your MATLAB path. Re-run the `addpath` line from step 2 inside the `mcode` folder.



## Data

|Record|Contents|
|-|-|
|100, 101, 103|Mostly normal beats (main analysis)|
|106|Many PVCs (abnormal beats, harder case)|

Each record has three files: `.hea` (header), `.dat` (signal), `.atr` (beat annotations). All use lead MLII (channel 1), sampled at 360 Hz.

