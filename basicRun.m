clear all; close all;
% rng(1994);

%% Initialization
fs = 1e6;
symbRate = 1e6;
wf = Waveform('waveformId', 0);
n = 1;

%% Configure parameters
% Modulator
txm = TxModulator();
txm.gf.BT = 0.35;   
txm.gf.SPS = 4;
txm.gf.spanSymbols = 8;
txm.gm.lutSize = 4096;
txm.gm.accBits = 32;
txm.gm.bitGainReduct = 7;


% Demodulator
% rxd = RxDemodulator();
rxd = 0;

% Encoder

% Decoder





%% Perform SNR calculation
txb = simWithAwgn(fs, symbRate, wf, txm, rxd, n);
symbVec = txb{1}.symbVector;
bitVec = txb{1}.bitVector;


%%Log the output data of each module to a csv files
logBitsToCSV(txb{1}.pldEncBits, 'Logging/encoder_out.csv');
logBitsToCSV(txb{1}.bitVector, 'Logging/hop_builder_out.csv');
logInt32StreamToCSV(txb{1}.filtrdBitVector, 'Logging/gaussian_filter_out.csv');
writeComplexVectorAsIntToCSV(txb{1}.symbVector, 'Logging/mapper_out.csv');

%%Logging training and preamble data
logBitsToCSV(wf.prmbSeq, 'Logging/RTL_Inputs/prmbSeq.csv');
logBitsToCSV(wf.trngSeq, 'Logging/RTL_Inputs/trngSeq.csv');