% Function that simulates Detector/FSM
function [StateArray, PeakFinding] = main_rx_detector_test(to_plot, channel, wf, cc_signal, rxd)
% Detector FSM configuration setup
rxd_fsm = RxDetectorFsm;

% SNR loop
for esn0 = 1:length(channel.esn0_vec)
    cc_rx_signal = apply_channel(cc_signal, channel.esn0_vec(esn0), channel, wf);
    
    %% RRC Filter
    signal = rxd.rrc_rx(cc_rx_signal);
    
    rxb = rx_burst('waveform', waveform('waveform_id', wf.waveform_id));
    rxb.delay = rxd.rrc_rx.rrc_filt_order;
    events{1}.state = 0;
    %%
    sampleIdx = 1;
    StateArray = 3*ones(1,length(signal));
    PeakFinding = [];
    while(1)
        % Pass signal sample by sample to detector FSM
        burst_start = sampleIdx;
        burst_end   = burst_start  + (2 * wf.burst_length) - 1;
        if (burst_start>=length(signal)) || (burst_end>=length(signal))
            break
        end
        input_burst = signal(burst_start:burst_end+1);    
        events = rxd_fsm(rxb, rxd.rxd_waveform, input_burst);

        StateArray(burst_start:burst_end) = events{1}.state;

        switch (events{1}.state)
            case 1
                sampleIdx = sampleIdx + 1;
            case 2
                delta = events{1}.time_int - rxb.delay;
                PeakFinding = [PeakFinding sampleIdx + delta];
                sampleIdx = sampleIdx + (2 * wf.burst_length) + delta;
            case 3                
                delta = events{1}.time_int - rxb.delay;
                PeakFinding = [PeakFinding sampleIdx + delta];
                sampleIdx = sampleIdx + (2 * wf.burst_length) + delta;
        end
    end
end
end

