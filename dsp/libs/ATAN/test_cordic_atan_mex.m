% This script tests the 'cordic_atan_mex' function with known complex inputs.
close all
clear
clc

% Generate input: vector of complex samples with known phase
numSamples = 10;
amplitude = 1;
angles = linspace(-pi/2, pi/2, numSamples);  % Known phase angles

% Construct complex input: x + j*y = cos(angle) + j*sin(angle)
inputSignal = amplitude * exp(1j * angles);

% Call the MEX function
% Input format is cartin(1,16,14)
% Output format is phaseout(1,18,15)
estimatedPhase = cordic_atan_mex(inputSignal.*2^14);
estimatedPhase = estimatedPhase./2^15;

% Plot comparison between actual angle and estimated
figure;
plot(rad2deg(angles), 'r-', 'LineWidth', 1.5); hold on;
plot(rad2deg(estimatedPhase), 'b*', 'LineWidth', 1.5);
title('True Angle vs CORDIC ATAN Phase (degrees)');
grid on;

% Print numeric output
disp('Input Angles (rad) vs Estimated Angle (rad):');
disp(table(angles.', estimatedPhase, 'VariableNames', {'TrueAngle', 'CORDIC_Angle'}));
