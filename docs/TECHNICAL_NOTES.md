# UAV Near-Structure Inspection: Trajectory Planning & Disturbance Compensation Control

**Near-Shore Infrastructure UAV Inspection -- Close-Range Orbital Trajectory Planning and Disturbance Compensation Control Algorithm Simulation**

---

## 1. Project Background

Near-shore infrastructure -- bridge piers, offshore wind turbine foundations, ship hulls, and port facilities -- requires regular visual and structural inspection. These environments present unique challenges for UAV-based inspection:

- **Steady sea wind**: persistent off-shore breeze that pushes UAVs off trajectory
- **Random gusts**: turbulent wind fluctuations common in coastal environments
- **Near-structure aerodynamic effects**: when a UAV flies close to a large cylindrical structure (bridge pier, ship hull), airflow interactions create suction, local turbulence, and vortex shedding -- these can destabilize the UAV and cause collision risk

This project simulates these disturbances and compares three control strategies for maintaining precise circular/spiral inspection trajectories around cylindrical structures.

## 2. Platform: Industrial UAV

This project uses an **existing industrial UAV platform** -- the DJI Matrice 350 RTK class -- as the engineering baseline. **Hardware is not the innovation; the algorithm is.**

| Parameter | Value | Notes |
|-----------|-------|-------|
| Mass (bare) | 6.5 kg | Point-mass model; mass cancels in acceleration-based control |
| Takeoff mass | 9.2 kg | With LiDAR + RGB payload |
| Max speed | 15 m/s | P-mode horizontal |
| Max acceleration | 4 m/s2 | Per-axis limit |
| Max endurance | 55 min | Sufficient for inspection missions |
| Payload | LiDAR + RGB | Zenmuse L2 equivalent |

### Near-Shore Adaptations (Engineering Assumptions, Not Simulated)

- Anti-corrosion coating on airframe and motor housings
- Sealed battery compartment with desiccant packs
- Hydrophobic lens protection film
- Salt-spray resistant fasteners (316 stainless steel)
- Conformal coating on ESCs and flight controller PCB

These adaptations ensure platform survivability in the coastal environment. They are engineering givens, not research contributions.

## 3. Algorithm Innovation

The **core contribution** is the **Disturbance Compensation Controller**:

1. **Disturbance Observer**: estimates unknown disturbance acceleration from velocity change and commanded control
   ```
   d_hat(k) = alpha * d_hat(k-1) + (1-alpha) * a_error(k)
   where a_error = (v(k) - v(k-1))/dt - u(k-1)
   ```

2. **Feedforward Compensation**: subtracts the estimated disturbance from the nominal control
   ```
   u(k) = u_lqr(k) - beta * d_hat(k)
   ```

This is a lightweight, model-free approach that does not require:
- Wind sensors or air-data probes
- Prior knowledge of the aerodynamic field around the structure
- Complex CFD pre-computation

It works as a plug-in on top of any baseline controller (PID, LQR, etc.).

### Compared Controllers

| Controller | Description |
|------------|-------------|
| **PID** | Proportional-derivative-integral on position/velocity errors + feedforward |
| **LQR** | Optimal linear quadratic regulator for double-integrator dynamics |
| **DistComp** | LQR baseline + disturbance observer + feedforward compensation (proposed) |

## 4. Disturbance Model

Three components are modeled in `src/disturbance_model.m`:

1. **Constant wind**: steady vector `[0.25, 0.15, 0.05]` m/s2 (equivalent acceleration)
2. **Random gusts**: colored noise (1st-order low-pass filtered white noise, tau = 1.5 s, sigma = 0.4 m/s2)
3. **Near-structure effect**: radial suction with exponential decay from surface + tangential vortex shedding oscillation
   ```
   effect_gain = k_wall * exp(-surface_distance / lambda)
   d_radial = -effect_gain * radial_dir
   d_vortex = 0.15 * effect_gain * sin(2*pi*0.6*t) * tangential_dir
   ```

## 5. How to Run

### Requirements

- **MATLAB R2020b or later** (tested on R2020b+)
- **No toolbox dependencies required** -- runs on base MATLAB
- Optional: Control System Toolbox (LQR will use analytical fallback if unavailable)

### Quick Start

```matlab
% Open MATLAB in the uav3/ directory, then:
>> main
```

This runs all 3 scenarios x 3 controllers = 9 simulations, computes metrics, generates 5 figures, and creates a 3D animation. All results are saved to `results/`.

### Run Individual Components

```matlab
addpath('config', 'src');
uav_p = uav_params();
sp = sim_params();

% Run one simulation
result = simulate_uav('C', 'DistComp', uav_p, sp);

% Generate reference trajectory only
ref = generate_inspection_path(sp);

% Test disturbance model
[d, gs] = disturbance_model([13;0;10;0;5;0], sp, 0, sp.scenario_C, zeros(3,1));
```

## 6. File Structure

```
uav3/
├── README.md                          # This file
├── main.m                             # Entry point, run all experiments
├── config/
│   ├── uav_params.m                   # UAV physical parameters
│   └── sim_params.m                   # Simulation, trajectory, disturbance, controller config
├── src/
│   ├── generate_inspection_path.m     # Reference spiral trajectory generator
│   ├── disturbance_model.m            # Wind, gust, near-structure disturbance
│   ├── controller_pid.m               # PID controller
│   ├── controller_lqr.m               # LQR controller (with analytical fallback)
│   ├── controller_disturbance_comp.m  # Proposed disturbance compensation controller
│   ├── simulate_uav.m                 # Single simulation runner
│   ├── compute_metrics.m              # Performance metric computation
│   ├── plot_results.m                 # 5-panel result visualization
│   └── animate_simulation.m           # 3D animation
└── results/
    └── .gitkeep                       # Output directory (PNG figures)
```

## 7. Experiment Scenarios

| Scenario | Constant Wind | Random Gusts | Near-Structure Effect |
|----------|:---:|:---:|:---:|
| **A** Baseline | No | No | No |
| **B** Open-sea wind | Yes | Yes | No |
| **C** Near-structure | Yes | Yes | Yes |

Each scenario runs all three controllers for comparison.

## 8. Evaluation Metrics

| Metric | Description |
|--------|-------------|
| **Mean Tracking Error** | Average Euclidean distance from reference position (m) |
| **Max Tracking Error** | Worst-case position deviation (m) |
| **RMS Tracking Error** | Root-mean-square position error (m) |
| **Min Surface Distance** | Closest approach to the cylinder surface (m) |
| **Safety Violations** | Number of time steps where distance < d_safe (5 m) |
| **Control Effort** | Integrated squared control input sum(||u||2)*dt (m2/s3) |
| **Path Completion Ratio** | Fraction of trajectory completed (always 1.0) |

## 9. Expected Results & Defense Talking Points

### Expected Findings

- **Scenario A (no disturbance)**: All three controllers perform similarly. LQR and DistComp reduce to near-identical behavior.
- **Scenario B (wind + gusts)**: PID shows steady-state error from constant wind. LQR rejects constant disturbance better. DistComp shows mild improvement.
- **Scenario C (near-structure)**: PID may violate safety distance near the structure. LQR struggles with the nonlinear near-wall effect. **DistComp shows clear advantage** -- the disturbance observer captures the position-dependent near-wall disturbance and compensates proactively.

### Defense / Presentation Template

> This project demonstrates that a lightweight disturbance observer with feedforward compensation can significantly improve trajectory tracking accuracy for UAV inspection near large structures in windy coastal environments. The key advantage over pure feedback control (PID/LQR) is that the observer estimates the disturbance in real time and compensates before large tracking errors develop. The method requires no additional sensors or prior knowledge of the aerodynamic field around the structure. It is computationally inexpensive and can be deployed as a software update on existing industrial UAV platforms.

## 10. Simulation Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| dt | 0.02 s | Simulation time step (50 Hz) |
| T_total | 60 s | Total simulation duration |
| R (cylinder) | 8.0 m | Structure radius |
| H (cylinder) | 30.0 m | Structure height |
| d_safe | 5.0 m | Safe inspection distance |
| Orbit radius | 13.0 m | = R + d_safe |
| omega | 0.35 rad/s | Angular rate (~18 s/rev) |
| vz_spiral | 0.20 m/s | Vertical climb rate |

## 11. Limitations & Future Work

### Limitations
- Point-mass UAV model ignores attitude dynamics, rotor aerodynamics, and sensor noise
- Disturbance is purely additive acceleration -- no rotational moments
- Near-structure effect is an exponential decay model -- not CFD-validated
- No GPS-denied or sensor-fusion component

### Future Extensions
- Replace point-mass model with 6-DOF quadrotor dynamics (UAV Toolbox optional)
- Add sensor models (LiDAR point cloud, camera FOV) for inspection coverage metrics
- Implement MPC (Model Predictive Control) for comparison
- Validate against CFD data or wind-tunnel measurements
- Add GPS-denied state estimation (visual-inertial odometry)
- Extend to multi-UAV coordinated inspection

## 12. References

- DJI Matrice 350 RTK specifications: https://www.dji.com/matrice-350-rtk
- Disturbance Observer-Based Control: Chen, W.H., et al. "Disturbance-Observer-Based Control and Related Methods -- An Overview." IEEE TIE, 2016.
- Wind disturbance rejection for multirotors: Waslander, S., & Wang, C. "Wind Disturbance Estimation and Rejection for Quadrotor UAVs." JFR, 2009.
- UAV bridge inspection: Khaloo, A., et al. "Unmanned aerial vehicles in structural health monitoring." SHM, 2018.


---

## 13. Simulation Tiers

This project includes two simulation tiers:

### Tier 1: 3D Point-Mass Model (`main.m`)

The original simplified model. Treats the UAV as a point mass with direct acceleration control.
Best for fast iteration on disturbance modeling and controller design.

**Entry point**: `>> main`

### Tier 2: 6-DOF + Vision + Autonomous Re-Inspection (`main_6dof_vision.m`)

Full 6-degree-of-freedom quadrotor model with mass, inertia, attitude (roll/pitch/yaw),
body angular rates, thrust and torque control inputs with saturation, cascade
position+attitude controller, disturbance observer with feedforward compensation,
geometric-probabilistic vision proxy model, and autonomous re-inspection decision-making.

**Entry point**: `>> main_6dof_vision`

---

## 14. Six-DOF Dynamics Model

The 6-DOF model in `src/dynamics_6dof.m` significantly upgrades the original point-mass model.

### State Vector (12x1)
```
x = [px; py; pz; vx; vy; vz; phi; theta; psi; p; q; r]
```
where phi, theta, psi are ZYX Euler angles and p, q, r are body-frame angular rates.

### Control Input (4x1)
```
u = [T; tau_phi; tau_theta; tau_psi]
```
- T: total thrust along body z-axis (N)
- tau_*: control torques (N*m)

### Equations of Motion
```
p_dot = v
v_dot = (1/m)*R*[0;0;T] + [0;0;-g] + d_trans
eta_dot = W(phi,theta) * omega_body
omega_dot = I_inv * (tau_ctrl + tau_dist - omega x (I*omega))
```

### Parameter Estimation

**Important**: DJI does not publish complete inertia, propeller aerodynamic coefficients,
or motor parameters. This project estimates equivalent parameters from publicly available
dimensions and mass data:

- Body dimensions: 0.81 x 0.67 x 0.43 m (estimated from published specs)
- Inertia: cuboid approximation Ixx=(1/12)*m*(Ly^2+Lz^2), etc.
- Max thrust: 2.2*m*g (conservative thrust-to-weight ratio)
- Torque limits: estimated from thrust and arm geometry

### 6-DOF Controllers

| Controller | File | Description |
|------------|------|-------------|
| 6DOF-Cascade | controller_6dof_cascade.m | Outer PD -> thrust + attitude -> inner PD |
| 6DOF-DistComp | controller_6dof_distcomp.m | Cascade + disturbance observer + feedforward |

---

## 15. Vision Recognition Model

The vision system (`camera_observation_model.m`, `vision_detection_model.m`) is a
**geometric-probabilistic proxy model** -- it does NOT train or run a real neural network.
This is a deliberate choice for a course-level simulation.

### Camera Model
- Simulates RGB camera (Zenmuse L2 equivalent) with 70H x 55V deg FOV
- Visibility: distance in [2,20]m, within FOV cone, view angle OK
- Image quality Q = q_dist * q_angle * q_motion * q_fog

### Defect Detection
- P_detect = sigmoid(a*(Q-q0) + b*severity) for defective cells
- P_fp = fp_max*(1-Q) for clean cells
- Accumulated probability uses Bayesian-like update over observations

### Limitations (Explicitly Acknowledged)
- No real image processing or CNN inference
- Surface grid is simplified cylindrical mesh
- Optical effects (glare, shadow) not modeled
- Camera gimbal stabilization assumed perfect
- **Future**: replaceable with trained crack detection network

---

## 16. Autonomous Re-Inspection Decision

The decision module (`autonomous_reinspection_decision.m`) enables perception-driven
autonomous inspection with utility-based waypoint selection.

### Candidate Selection
Cells flagged for re-inspection if:
1. defect_probability > 0.65 (likely defect)
2. 0.35 < defect_probability < 0.65 (uncertain)
3. best_quality < 0.55 and observed (poor image)
4. Defect neighbourhood (optional)

### Utility-Based Ranking
U = w_defect*P + w_uncertainty*U + w_quality*(1-Q) + w_severity*S - w_path*D - w_risk*R

Top N (max 8) candidates selected, waypoints at standoff distance from surface.

---

## 17. Updated File Structure

```
uav3/
├── README.md
├── main.m                        # Tier 1: 3D point-mass
├── main_6dof_vision.m            # Tier 2: 6-DOF + vision + re-inspection
├── config/
│   ├── uav_params.m              # Tier 1 UAV params
│   ├── uav_m350_params.m         # Tier 2 6-DOF UAV params
│   ├── sim_params.m              # Shared simulation params
│   ├── vision_params.m           # Camera and vision params
│   └── decision_params.m         # Re-inspection decision params
├── src/
│   ├── generate_inspection_path.m        # Tier 1 reference
│   ├── generate_inspection_path_6dof.m   # Tier 2 reference + yaw
│   ├── disturbance_model.m               # Tier 1 disturbance
│   ├── disturbance_model_6dof.m          # Tier 2 disturbance + torque
│   ├── controller_pid.m / _lqr.m / _disturbance_comp.m  # Tier 1
│   ├── controller_6dof_cascade.m         # Tier 2 cascade
│   ├── controller_6dof_distcomp.m        # Tier 2 cascade + observer
│   ├── dynamics_6dof.m                   # 6-DOF equations
│   ├── euler_to_rotm_zyx.m              # Rotation matrix
│   ├── euler_rates_matrix.m             # Euler rate transform
│   ├── saturate_6dof_control.m          # Control clamping
│   ├── simulate_uav.m                    # Tier 1 runner
│   ├── simulate_uav_6dof_vision.m        # Tier 2 runner
│   ├── generate_surface_grid.m           # Cylinder grid
│   ├── generate_surface_defects.m        # Random defects
│   ├── camera_observation_model.m        # Visibility + quality
│   ├── vision_detection_model.m          # Detection probability
│   ├── autonomous_reinspection_decision.m # Candidate selection
│   ├── generate_reinspection_path.m      # Revisit waypoints
│   ├── compute_metrics.m                 # Tier 1 metrics
│   ├── compute_metrics_6dof_vision.m     # Tier 2 metrics
│   ├── plot_results.m                    # Tier 1 plots
│   ├── plot_results_6dof_vision.m        # Tier 2 plots
│   └── animate_simulation.m              # 3D animation
└── results/
    └── .gitkeep
```

---

## 18. Updated Defense Summary

This project adopts a mature industrial UAV platform (DJI Matrice 350 RTK class with
LiDAR + RGB payload) and does not redesign hardware. The innovations are algorithmic:

1. **Near-shore composite disturbance modeling** -- constant wind + colored-noise gusts
   + position-dependent near-structure aerodynamic effects (radial suction + vortex shedding)
   with both translational and rotational components
2. **6-DOF disturbance compensation control** -- cascade position/attitude controller
   augmented with a translational disturbance observer and feedforward compensation,
   requiring no additional sensors
3. **Vision recognition proxy model** -- geometric visibility + image quality probability
   model simulating RGB inspection (designed to be replaceable with a real CNN)
4. **Defect-confidence-driven autonomous re-inspection** -- utility-based selection of
   revisit waypoints for uncertain, low-quality, or likely defective regions

Simulation results demonstrate that disturbance compensation reduces trajectory tracking
error compared to standard cascade control. In the latest seeded run, autonomous
re-inspection selected eight revisit waypoints but did not improve defect recall; this
remains a documented limitation and a target for future planner/perception tuning.

---

## 19. Real Dataset Defect Classifier: SDNET2018 Integration

The project now supports an optional real-image defect classifier trained on
SDNET2018-compatible crack/non-crack images. This upgrades the vision module from a
purely hand-built probability proxy to a data-calibrated perception module.

### Dataset Placement

Download SDNET2018 and place it under:

```
uav3/data/SDNET2018/
```

The loader supports common SDNET-style class folders such as `CD`, `UD`, `CW`, `UW`,
`CP`, `UP`, and generic folders such as `Crack` and `NonCrack`.

### Train the Lightweight CNN

Run:

```matlab
>> train_sdnet_classifier
```

The script trains a small CNN for binary defect classification and saves:

```
models/sdnet_lightweight_cnn.mat
models/sdnet_patch_library.mat
results/fig_sdnet_training_confusion.png
```

The saved model includes test accuracy, precision, recall and F1 score.

### Evaluate the Saved Model

Run:

```matlab
>> evaluate_sdnet_classifier
```

This prints the classifier metrics and saves a small sample prediction figure:

```
results/fig_sdnet_classifier_samples.png
```

### Connection to the UAV Inspection Simulation

When `models/sdnet_lightweight_cnn.mat` exists, `main_6dof_vision.m` automatically
loads it through `initialize_defect_classifier.m`. The default integration mode is
`calibrated_proxy`, which uses the trained model's validation metrics to calibrate
the defect probability inside `vision_detection_model.m`.

This keeps the 6-DOF simulation fast while still grounding the visual defect
probability in a real trained classifier. The autonomous re-inspection module then
uses this probability as before:

```
defect_probability -> autonomous_reinspection_decision -> revisit waypoints
```

For small debugging runs, `config/ml_classifier_params.m` can be changed to:

```matlab
p.classifier_mode = 'sampled_image_classifier';
```

That mode samples real SDNET image patches and calls the trained CNN during the
simulation, but it is slower.

### Defense Explanation

In the defense, this part can be described as:

> A lightweight CNN is trained using the public SDNET2018 concrete crack dataset.
> The trained model outputs crack probability, which is connected to the UAV
> surface-grid inspection module. The re-inspection planner then selects revisit
> waypoints based on defect probability, uncertainty and imaging quality. This
> makes the inspection strategy data-driven instead of purely hand-designed.
