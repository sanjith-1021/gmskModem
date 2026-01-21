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
rxd = RxDemodulator();
rxd.waveform = wf;


% Encoder

% Decoder





%% Perform SNR calculation
txb = simWithAwgn(fs, symbRate, wf, txm, rxd, n);
symbVec = txb{1}.symbVector;
bitVec = txb{1}.bitVector;
rxOut = rxd(symbVec);

%% Log RX outputs
if ~isempty(rxOut)
    rxDphi = rxOut{1}.symbVector;
    rxCum = rxOut{1}.cumSamples;
    writematrix(rxDphi, 'Logging/rx_demapped_dphi.csv');
    writematrix([real(rxCum), imag(rxCum)], 'Logging/rx_cum_samples.csv');

    % Side-by-side TX/RX bit comparison (burst mask-aligned length)
    txBits = double(txb{1}.bitVector(:));
    rxBits = double(rxOut{1}.bitVector(:));
    k = min(numel(txBits), numel(rxBits));
    writematrix([txBits(1:k), rxBits(1:k)], 'Logging/tx_rx_bits_compare.csv');

    % Payload-only comparison (encoded payload positions)
    txPld = double(txb{1}.pldEncBits(:));
    rxPld = double(rxOut{1}.pldEncBits(:));
    kpld = min(numel(txPld), numel(rxPld));
    writematrix([txPld(1:kpld), rxPld(1:kpld)], 'Logging/tx_rx_payload_compare.csv');
end


%%Log the output data of each module to a csv files
logBitsToCSV(txb{1}.pldEncBits, 'Logging/encoder_out.csv');
logBitsToCSV(txb{1}.bitVector, 'Logging/hop_builder_out.csv');
logInt32StreamToCSV(txb{1}.filtrdBitVector, 'Logging/gaussian_filter_out.csv');
writeComplexVectorAsIntToCSV(txb{1}.symbVector, 'Logging/mapper_out.csv');

%%Logging training and preamble data
logBitsToCSV(wf.prmbSeq, 'Logging/RTL_Inputs/prmbSeq.csv');
logBitsToCSV(wf.trngSeq, 'Logging/RTL_Inputs/trngSeq.csv');



rxPldBits = rxOut{1}.pldEncBits(:);             % final recovered payload (encoded) bits
writematrix(double(rxPldBits), 'Logging/rx_payload_bits.csv');


txPldBits = txb{1}.pldEncBits(:);               % sent payload (encoded) bits
writematrix(double(txPldBits), 'Logging/tx_payload_bits.csv');



k = min(numel(txPldBits), numel(rxPldBits));
cmp = [double(txPldBits(1:k)), double(rxPldBits(1:k)), double(txPldBits(1:k) ~= rxPldBits(1:k))];
writematrix(cmp, 'Logging/tx_rx_payload_compare_with_error.csv');
