% run batch detector simulation
clear all
close all
clc

run_batch = true; % option for running other script
pathToMat = 'debug/220803_det_compare_multi/';

% default parameters for all runs
parm_default.preamble_len = 256;
parm_default.fft_size = 4;          % only size 4 supported!
parm_default.limit_check = 5;
parm_default.limit_treking = 2;
parm_default.win_len = 5;
parm_default.thr = 16.0e6;          % threshold for correlator output, 
parm_default.ma_en = false;         % false for fixed threshold, true for moving average
parm_default.ma_size = 64;
parm_default.ma_coef_check = 6.75;
parm_default.ma_coef_treking = 4;
parm_default.engineDebug = false;

% change to individual 
parm_batch = repmat(parm_default, 1, 5);

parm_batch(1).ma_en = false;
parm_batch(1).thr = 16.0e6;

parm_batch(2).ma_en = true;
parm_batch(2).ma_size = 64;
parm_batch(2).ma_coef_check = 6.75;

parm_batch(3).ma_en = true;
parm_batch(3).ma_size = 128;
parm_batch(3).ma_coef_check = 7.0;

parm_batch(4).ma_en = true;
parm_batch(4).ma_size = 256;
parm_batch(4).ma_coef_check = 7.0;

parm_batch(5).ma_en = true;
parm_batch(5).ma_size = 512;
parm_batch(5).ma_coef_check = 6.0;

% simulation parameters
ch.esn0_vec = -8.5 : 0.5 : -1.0;
burst_number = 1000;
test_num = 1000;

falseAlarmBatch = cell(1, length(parm_batch));
frameFoundBatch = cell(1, length(parm_batch));
frameLossBatch = cell(1, length(parm_batch));
synchOffsetStdBatch = cell(1, length(parm_batch));
for prmIdx = 1 : length(parm_batch)
    parm = parm_batch(prmIdx);
    
    run('run_det_cpp.m');
    
    falseAlarmBatch{prmIdx} = falseAlarmTask;
    frameFoundBatch{prmIdx} = frameFoundTask;
    frameLossBatch{prmIdx} = frameLossTask;
    synchOffsetStdBatch{prmIdx} = synchOffsetStdTask;
    
    % save to file with different date prefix each time to prevent overwriting
    file_str = datestr(datetime('now'), 'yyyymmdd_hhMMss');
    file_str = [pathToMat file_str '_det.mat'];
    save(file_str, "parm", ...
                   "burst_number", ...
                   "test_num", ...
                   "ch", ...
                   "falseAlarmTask", ...
                   "frameFoundTask", ...
                   "frameLossTask", ...
                   "synchOffsetStdTask");
end
%% plots
clear all
close all

pathToMat = 'debug/220803_det_compare_multi/';

matList = dir(fullfile(pathToMat, '*.mat'));
% exclude if needed
% matList(1) = [];
plotColor = ['r', 'b', 'g', 'm', 'c'];

% plot loss rate
H = figure;
for fileIdx = 1 : length(matList)
    load(fullfile(matList(fileIdx).folder, matList(fileIdx).name));
    
    frameTotal = frameTotal - parm.limit_check * test_num;
    frameLossRate = frameLossTotal / frameTotal;
    esn0_vec = ch.esn0_vec;
    rateFit = berfit(esn0_vec, frameLossRate, esn0_vec);
    semilogy(esn0_vec, rateFit, ['-' plotColor(fileIdx)], ...
             esn0_vec, rateFit, ['x' plotColor(fileIdx)]);
    hold on
    if (parm.ma_en)
        legendStr = sprintf("Moving Average. size = %d, coef = %.2f", ...
                            parm.ma_size, ...
                            parm.ma_coef_check);
    else
        legendStr = sprintf("Fixed");
    end
    legendSet(2 * fileIdx - 1) = legendStr;
    legendSet(2 * fileIdx) = ""; % no legend 
end
legend(legendSet, 'Location', 'southwest');
ylabel('Detector Frame Loss Rate');
xlabel('EsN0, dB');
xlim([esn0_vec(1) esn0_vec(end)]);
grid on

% plot time offset error
H = figure;
for fileIdx = 1 : length(matList)
    load(fullfile(matList(fileIdx).folder, matList(fileIdx).name));
    plot(esn0_vec, synchOffsetStdTotal, ['-x' plotColor(fileIdx)]);
    hold on
    if (parm.ma_en)
        legendStr = sprintf("Moving Average. size = %d, coef = %.2f", ...
                            parm.ma_size, ...
                            parm.ma_coef_check);
    else
        legendStr = sprintf("Fixed");
    end
    legendSet(fileIdx) = legendStr;
end
legend(legendSet, 'Location', 'northeast');
ylabel('STD Time Offset Error, sample');
xlabel('EsN0, dB');
xlim([esn0_vec(1) esn0_vec(end)]);
grid on