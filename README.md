# Autonomous UAV Inspection Near Large Structures

MATLAB simulation of an industrial UAV performing close-range infrastructure inspection under wind, gust, and near-structure aerodynamic disturbances.

The project combines 6-DOF flight dynamics, disturbance-observer-based control, vision-quality modelling, SDNET2018 crack classification, and confidence-driven autonomous re-inspection.

![6-DOF inspection trajectory](results/fig_6dof_trajectory.png)

## Highlights

- Two simulation levels: a fast point-mass model and a full 6-DOF quadrotor model.
- Composite disturbance model with steady wind, coloured gust noise, wall suction, and vortex shedding.
- Cascade position-attitude control enhanced by online disturbance estimation and feedforward compensation.
- Camera field-of-view and image-quality model for cylindrical infrastructure surfaces.
- Lightweight CNN trained on SDNET2018-compatible crack and non-crack images.
- Autonomous re-inspection planner that ranks uncertain or high-risk surface cells.

## System Pipeline

```text
Inspection trajectory
        |
        v
6-DOF UAV dynamics <--- wind and near-structure disturbances
        |
        v
Camera visibility and image quality
        |
        v
Crack probability / uncertainty
        |
        v
Utility-based re-inspection waypoints
```

## Representative Results

### Flight and Control

The simulation compares standard feedback control with disturbance compensation while the UAV follows a close-range inspection trajectory.

| Trajectory tracking | Attitude response |
|---|---|
| ![Tracking error](results/fig_6dof_tracking_error.png) | ![Attitude response](results/fig_6dof_attitude.png) |

Latest reproducible Scenario C results:

| Metric | Cascade | Disturbance compensation | Change |
|---|---:|---:|---:|
| Mean tracking error | 0.678 m | 0.558 m | -17.7% |
| RMS tracking error | 0.747 m | 0.632 m | -15.4% |
| Minimum surface distance | 4.573 m | 4.776 m | +0.203 m |
| Safety-distance violations | 352 | 120 | -65.9% |

### Vision and Re-inspection

The perception module maps inspection quality and defect confidence onto the structure surface, then selects additional viewpoints for uncertain or likely defective regions.

In the latest seeded run, the planner selected eight re-inspection waypoints but did not improve defect recall. The result is retained as an honest baseline for future planner and perception improvements.

| Surface inspection map | Re-inspection decision |
|---|---|
| ![Surface map](results/fig_vision_surface_map_before_after.png) | ![Re-inspection decision](results/fig_reinspection_decision.png) |

### Crack Classifier

The optional SDNET2018 evaluation contains 1,000 balanced test images and achieved:

- Accuracy: **81.0%**
- Crack precision: **78.6%**
- Crack recall: **85.2%**
- Crack F1 score: **81.8%**

![SDNET2018 confusion matrix](results/fig_sdnet_external_test_confusion.png)

## Quick Start

### Requirements

- MATLAB R2020b or later
- Base MATLAB for the simulation
- Deep Learning Toolbox and Image Processing Toolbox for CNN training/evaluation

### Run the Fast Simulation

```matlab
main
```

### Run the 6-DOF Vision Simulation

```matlab
main_6dof_vision
```

### Train and Evaluate the Crack Classifier

Place an SDNET2018-compatible dataset in `data/SDNET2018/`, then run:

```matlab
train_sdnet_classifier
evaluate_sdnet_classifier
```

Dataset images are intentionally not included in this repository.

## Project Structure

```text
.
|-- config/                     Simulation, UAV, vision, and ML parameters
|-- src/                        Dynamics, controllers, perception, and planning
|-- scripts/                    Evaluation, tuning, and figure-generation tools
|-- models/                     Lightweight trained classifier
|-- results/                    Selected figures and evaluation metrics
|-- main.m                      Point-mass simulation entry point
|-- main_6dof_vision.m          6-DOF vision simulation entry point
|-- train_sdnet_classifier.m    CNN training entry point
`-- evaluate_sdnet_classifier.m CNN evaluation entry point
```

More detailed equations, assumptions, parameters, and limitations are documented in [docs/TECHNICAL_NOTES.md](docs/TECHNICAL_NOTES.md).

## Engineering Scope

This is an algorithm-focused simulation rather than a flight-tested production system. The DJI Matrice 350 RTK class is used only as a parameter baseline. Inertia, torque limits, near-wall airflow, and camera behaviour include engineering approximations that should be validated with flight tests, CFD, or wind-tunnel data before deployment.

## Resume Summary

> Developed a MATLAB-based autonomous UAV inspection system integrating 6-DOF dynamics, disturbance-observer-based control, SDNET2018 crack classification, and uncertainty-driven re-inspection planning for near-structure operation in coastal wind conditions.
