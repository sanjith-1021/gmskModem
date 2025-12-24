clear; close all;
% rng(1994);
% rng(320, 'twister');

%% Initialization

fs = 1e6;
symbRate = 1e6;
wf = Waveform('waveformId', 0);
n = 100;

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
[ccSig, txb] = simWithAwgn(fs, symbRate, wf, txm, rxd, n);
symbVec = txb{1}.symbVector;
bitVec = txb{1}.bitVector;