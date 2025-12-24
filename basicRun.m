clear all; close all;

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
txm.gm.lutSize = 512;


% Demodulator
% rxd = RxDemodulator();
rxd = 0;

% Encoder

% Decoder





%% Perform SNR calculation
txb = simWithAwgn(fs, symbRate, wf, txm, rxd, n);
symbVec = txb{1}.symbVector;
bitVec = txb{1}.bitVector;