clear all
close all
clc

% Parameters
tx_waveform_id = 2;
waveform_id = tx_waveform_id;
burst_number = 1;
ch.symbol_rate = 250e3;
ch.carr_offset_Hz = 5000;
ch.oversampling_factor = 2;
ch.esn0_vec = -5;
ch.delay = 0;
Fs = ch.symbol_rate*ch.oversampling_factor;
% Chanel filter
chan_filt_set_num = 100;
chan_filt_tap_num = 11;
ch.chan_coeff_set = interpolator_taps_calculation(chan_filt_tap_num, chan_filt_set_num);

% Source of information
wf = waveform('waveform_id', waveform_id);
k = wf.pld_length_inf_bytes * 8;
inf_blocks = randi(2, k, burst_number)-1;

% Generate Header
hdrgen = HeaderGen('waveform_id', waveform_id);
hdrgen();
header = hdrgen.header;

% Modulator configu+ration setup
roll_off = 0.20;
txm = TxModulator('rrc_bypass', 0);
txm.mpr.input_fracwidth = 12;
txm.mpr.bitwidth = 32;
txm.rrc.roll_off = roll_off;
txm.rrc.en_upsample=1;
txm.rrc.fixed_point = 0;
txm.mpr.fixed_point = 0;

% Turbo Encoder Configuration seup
enc = Rcs2TurboEnc;
enc.rcs2_fxp = 0;

% Header Encoder Configuration seup
hdr_enc = HeaderRmEnc;

% DeModulator configuration setup
rxd = RxDetector_test('rxd_waveform', wf, 'rrc_bypass', 0);
rxd.dtct.bypass = 0;
rxd.dtct.fixed_point = 0;
rxd.display_on = 0;

rxd.rrc_rx.rrc_filt_order = 40;
rxd.fixed_point = 0;
rxd.rrc_rx.fixed_point = 0;
rxd.hdr_recovery.bypass = 0;

tx_bursts = cell(burst_number, 1);
for i=1:burst_number
  tx_bursts{i} = tx_burst('waveform', wf);
  tx_bursts{i}.pld_inf_bits = inf_blocks(:, i);
  tx_bursts{i}.hdr_inf_bits = header;
end

for i=1:burst_number
  enc(tx_bursts{i});
  hdr_enc(tx_bursts{i});
end

% MOD_TX, CC
delay = 3;
cc_signal = txm(0, tx_bursts);
cc_signal = [cc_signal(end-delay+1:end); cc_signal];
test_num = 100000;
drops = zeros(test_num,1);
first_track_idx = zeros(test_num,1);
tic
point = [];

synchLoss = 0;
numLossPckt = 0;

DetectLen = zeros(1,test_num);
MaxPos = zeros(1,test_num);

SynchPos = delay+1:2*wf.burst_length:length(cc_signal);

parfor i = 1:test_num
    rng(i)
    [Len, MaxP] = main_rx_detector_test_FM(0, ch, wf, cc_signal, rxd);
    MaxPos(i) = MaxP;
    DetectLen(i) = length(Len);
%     track_idx = (find(StateArray==3));
%     lossFind = strfind(StateArray,[3 1]);
%     if ~isempty(lossFind)
%         numLossPckt = numLossPckt + fix((length(cc_signal) - lossFind(1))/(2 * wf.burst_length));
%     end
%     synchLoss = synchLoss + length(lossFind);
%     
%     if isempty(track_idx)
%         track_idx =0;
%     end
%     first_track_idx(i) = track_idx(1);
%     drops(i) = sum(StateArray(first_track_idx(i):end)~=3);
%     figure(H);
%     plot((1:length(StateArray))/Fs, StateArray, '.-', SynchPos/Fs, ones(1,length(SynchPos)) ,'ro' , PeakFinding/Fs, ones(1, length(PeakFinding)), 'g+' );
%     hold on
end
figure(12);
histogram(DetectLen,test_num)
title('Peak length')
xlabel('Samples')
ylabel('Counts');

figure(22);
histogram(MaxPos,test_num)
title('Peak position')
xlabel('Sample number')
ylabel('Counts');

% figure(H);
% title('Changing state in FSM')
% xlabel('Time, s')
% ylabel('State number');
% toc

% H = figure(21);
% histogram(first_track_idx,test_num)
% title(['Track detector block number synch. EsNo = ' num2str(ch.esn0_vec) 'dB, Frequency shift = ' num2str(ch.carr_offset_Hz) ' Hz'])
% xlabel('Block number')
