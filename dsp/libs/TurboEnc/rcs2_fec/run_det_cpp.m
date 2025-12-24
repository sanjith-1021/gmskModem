% detector simulation
% run from batch script or separately
if (~exist('run_batch', 'var'))
    clear all
    close all
    clc

    % detector parameters
    parm.preamble_len = 256;
    parm.fft_size = 4;          % only size 4 supported!
    parm.limit_check = 5;
    parm.limit_treking = 2;
    parm.win_len = 5;
    parm.thr = 16.0e6;         % threshold for correlator output, 
    parm.ma_en = false;        % false for fixed threshold, true for moving average
    parm.ma_size = 64;
    parm.ma_coef_check = 6.75;
    parm.ma_coef_treking = 4;
    parm.engineDebug = false;

    % simulation parameters
    ch.esn0_vec = -8.5 : 0.5 : -1.0;
    burst_number = 600;
    test_num = 1000;
end

% Parameters
tx_waveform_id = 2;
waveform_id = tx_waveform_id;
ch.symbol_rate = 250e3;
ch.oversampling_factor = 2;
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
txm.rrc.en_upsample = 1;
txm.rrc.fixed_point = 0;
txm.mpr.fixed_point = 0;

% Turbo Encoder Configuration setup
enc = Rcs2TurboEnc;
enc.rcs2_fxp = 0;

% Header Encoder Configuration setup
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
cc_signal = txm(0, tx_bursts);

% additional parameters for cpp model
test_sequence = wf.prmb;
test_sequence(test_sequence == 0) = 1;
test_sequence(test_sequence == 3) = -1;
ref_prmb = upsample(test_sequence, 2);
ref_prmb = int32(ref_prmb(1:parm.preamble_len));

% stats for ber plot
falseAlarmTask = zeros(1, length(ch.esn0_vec));
frameFoundTask = zeros(1, length(ch.esn0_vec));
frameLossTask = zeros(1, length(ch.esn0_vec));
synchLatency = 287;
synchOffsetStdTask = zeros(1, length(ch.esn0_vec));

%delete(gcp('nocreate'));
%parpool('AttachedFiles',{'definedetector.m','detectorInterface.dll'});

fprintf('Task start: %s\n', datestr(datetime('now')));
tic;
parfor esnIdx = 1 : length(ch.esn0_vec)
    det_fsm = clib.detector.Detector_fsm(ref_prmb, ...
                                         parm.fft_size, ...
                                         parm.limit_check, ...
                                         parm.limit_treking, ...
                                         parm.win_len, ...
                                         parm.thr, ...
                                         parm.ma_en, ...
                                         parm.ma_size, ...
                                         parm.ma_coef_check, ...
                                         parm.ma_coef_treking, ...
                                         parm.engineDebug);
    % clear variables to prevent warnings
    synchOffsetVec = [];
    falseAlarm = 0;
    frameFound = 0;
    frameLoss = 0;
    for i = 1 : test_num    
        % add delay
        ch_copy = ch;        
        delay = randi([512, wf.burst_length*2 - 512]);        
        cc_signal_delay = [cc_signal(end - delay + 1 : end); cc_signal];
        synchPosOrig = delay + 1:2*wf.burst_length:length(cc_signal_delay); 
        
        ch_copy.carr_offset_Hz = randi([-1000, 1000]);
        cc_rx_signal = apply_channel(cc_signal_delay, ch_copy.esn0_vec(esnIdx), ch_copy, wf);
        signal = rxd.rrc_rx(cc_rx_signal);

        % normalize inputs to sigma and cast to int16
        norm_coef = 1 / 3;
        cc_signal_delay = cc_rx_signal;
        cc_signal_delay = cc_signal_delay / std(cc_signal_delay); % like agc
        sig_re = real(cc_signal_delay);
        sig_im = imag(cc_signal_delay);
        sig_re = norm_coef * sig_re;
        sig_im = norm_coef * sig_im;
        sig_re = int16(sig_re * double(intmax("int16")));
        sig_im = int16(sig_im * double(intmax("int16")));
        clib_delay = clibArray("clib.detector.TDelay", length(sig_re));
        
        % run cpp detector
        det_fsm.reset();
        [clib_dv, clib_base_state] = det_fsm.process(sig_re, sig_im, clib_delay);
        
        % synchronisation error in samples
        synch_idx = find(clib_dv & (clib_base_state == 4));
        if ~isempty(synch_idx)
            synchPosFound = zeros(1, length(synch_idx));
            for idx = 1 : length(synch_idx)
                synchPosInt = double(clib_delay(synch_idx(idx)).integer);
                synchPosFrac = double(clib_delay(synch_idx(idx)).fractional) / 1024;
                synchPosFound(idx) =  synch_idx(idx) - synchLatency + synchPosInt + synchPosFrac;
            end
            
            % find time offset
            offsetMatrix = repmat(synchPosOrig, [1 length(synchPosFound)]);
            [synchOffset, closestIdx] = min(abs(synchPosFound - offsetMatrix'));
            frameFound = synchOffset < parm.win_len / 2;            
            synchOffsetVec = [synchOffsetVec synchOffset(frameFound)];
            falseAlarm = ~frameFound;            
            frameFound = sum(frameFound);
            falseAlarm = sum(falseAlarm);
            frameLoss = burst_number - parm.limit_check - frameFound;
        else
            falseAlarm = 0;
            frameFound = 0;
            frameLoss = burst_number - parm.limit_check;
        end
    end % for i = 1 : test_num
    falseAlarmTask(esnIdx) = falseAlarmTask(esnIdx) + falseAlarm;
    frameFoundTask(esnIdx) = frameFoundTask(esnIdx) + frameFound;
    frameLossTask(esnIdx) = frameLossTask(esnIdx) + frameLoss;
    synchOffsetStdTask(esnIdx) = std(synchOffsetVec);
end % parfor
toc

fprintf('Task finish: %s\n', datestr(datetime('now')));