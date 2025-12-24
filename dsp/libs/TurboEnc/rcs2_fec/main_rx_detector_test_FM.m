% Function that simulates Detector/FSM
function [DetectLen, MaxPos] = main_rx_detector_test_FM(to_plot, channel, wf, cc_signal, rxd)
% Detector FSM configuration setup
rxd_fsm = RxDetectorFsm;

% SNR loop
for esn0 = 1:length(channel.esn0_vec)
    snr_db = channel.esn0_vec(esn0) + 10*log10(wf.pld_map.get_bits()) - ...
        10*log10(channel.oversampling_factor);
    if channel.carr_offset_Hz ~= 0
        N = length(cc_signal);
        sym_rate = channel.symbol_rate;
        fs = 2 * sym_rate;
        freq_err = channel.carr_offset_Hz;
        freq_sig = exp(-1i*2*pi*freq_err*(1/fs)*(0:(N-1)));
        cc_signal_dop = cc_signal.*freq_sig.';
    else
        cc_signal_dop = cc_signal;
    end
    chan_delay = channel.delay;
    cc_delayed = conv(cc_signal_dop, channel.chan_coeff_set(:, chan_delay+1), 'same');
    cc_rx_signal = awgn(cc_delayed, snr_db,'measured');
    
    %% RRC Filter
    signal = rxd.rrc_rx(cc_rx_signal);
    
    rxb = rx_burst('waveform', waveform('waveform_id', wf.waveform_id));
    rxb.delay = rxd.rrc_rx.rrc_filt_order;
    events{1}.state = 0;
    %%
    z = zeros(size(signal));
    sampleIdx = 1;
%     StateArray = 3*ones(1,length(signal));
%     PeakFinding = [];
    while(1)
        % Pass signal sample by sample to detector FSM
        burst_start = sampleIdx;
        burst_end   = burst_start  + (2 * wf.burst_length) - 1;
        if (burst_start>=length(signal)) || (burst_end>=length(signal))
            break
        end
        input_burst = signal(burst_start:burst_end+1);    
        events = rxd_fsm(rxb, rxd.rxd_waveform, input_burst);

%         StateArray(burst_start:burst_end) = events{1}.state;
        MaxPos = events{1}.time_int;
        DetectLen = events{1}.more_treshold;
        break
%         switch (events{1}.state)
%             case 1
%                 sampleIdx = sampleIdx + 1;
%             case 2
%                 delta = events{1}.time_int - rxb.delay;
%                 PeakFinding = [PeakFinding sampleIdx + delta];
%                 sampleIdx = sampleIdx + (2 * wf.burst_length) + delta;
%             case 3                
%                 delta = events{1}.time_int - rxb.delay;
%                 PeakFinding = [PeakFinding sampleIdx + delta];
%                 sampleIdx = sampleIdx + (2 * wf.burst_length) + delta;
%         end
    end
end
end

