% detector simulation
% unload(clibConfiguration('detector'));
clear all
close all
clc

%% detector parameters
parm.engineDebug = false; % debugger
param.track_mod = false; % in track mode always thresh moede is in current
parm.thresh_mod = -1;

%% simulation parameters
ch.snr_vec =-2 : 2 : 20;% SNR vector
test_num = 100;% tests per snr
devide = 10;% devide test by devide factor
burst_number = 5;% number of frames per burst

%% Window genereation (for traacking mode)
win_frame = [zeros(1,3808)];
% win_frame(end-16-wait_wind:end-14+wait_wind) = 1; % win_frame(end-16:end-14)
win_frame(1898*2-5:1898*2+5) = 1;
win_in = [];
for i = 1:burst_number
    win_in = [win_in win_frame];
end
 win_in = [zeros(1,40), win_in, zeros(1,40)];% RRC out put problem

%% Parameters
tx_waveform_id = 0;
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

% Find pilots / preamble
preamble = 2*int32(wf.pilot)-1;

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
enc.rcs2_fxp = 1;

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
ref_prmb = [ref_prmb ; zeros(512 , 1)];
ref_prmb = int32(ref_prmb(1:136));

% stats for ber plot
falseAlarmTask = zeros(1, length(ch.snr_vec));
frameFoundTask = zeros(1, length(ch.snr_vec));
frameLossTask = zeros(1, length(ch.snr_vec));
synchLatency = 287;
synchOffsetStdTask = zeros(1, length(ch.snr_vec));

falseAlarm_ar = [];
frameFound_ar = [];
missedBur_ar = [];

%% copy parameters
burstLen = wf.burst_length;
delete(gcp('nocreate'))

% parpool('AttachedFiles',{'detectorTdmaInterface.dll',});
% delete(gcp('nocreate'));
det = Detector_TDMA('preamble', preamble, 'track_mode', param.track_mod ,'engineDebug', parm.engineDebug);
for snrIdx = 1 : length(ch.snr_vec)
a = linspace(1,100,100)-1;
p = zeros(1,100);
snr = ch.snr_vec(snrIdx);
fprintf('SNR = %d starts : %s\n', snr , (datetime('now')));
falseAlarm = 0;
frameFound = 0;
missed_bur = 0;
% delete(gcp('nocreate'));
for id = 1 : devide
    div_falseAlarm = 0;
    div_frameFound = 0;
    div_missed_bur = 0;
    parfor i = 1 : (test_num/devide)
        ch_copy = ch;    
        % rng(i,'twister')
        delay = randi([  (burstLen*3) , burstLen*7  ]);
        win_in_delay = randi([burstLen*2, delay]);
        apend_len = burstLen*4;% length of zeros to append in burst end
        % integer delay should be zero at track mode; win_in  created for
        % that setup
        delay = 0;
        win_in_delay = 0;
        apend_len = 0;
        cc_signal_delay = [(zeros(delay,1)*(0+0i)); cc_signal ; (zeros(apend_len,1)*(0+0i))];
        apnd_delay =  length(cc_signal_delay)-(win_in_delay );
        win_in = [zeros(1,win_in_delay+20+3000) , (zeros(1,apnd_delay-3000 )+1), zeros(1,20)];
        thresh_mod = zeros(1,length(win_in)) + parm.thresh_mod; % create thresh mode

        % channel
        cc_signal_delay = awgn(cc_signal_delay,snr);
        % ch_copy.carr_offset_Hz = randi([-1000, 1000]);
        % interleave_delay = randi([0, 99]); % fractional delay
        % cc_signal_delay = apply_channel(cc_signal_delay, ch_copy, wf,interleave_delay);% apply freq off , delay.

        % rrc filter
        cc_signal_delay = rxd.rrc_rx(cc_signal_delay);
        
        % %% save the bin
        % singnal_in = cc_signal_delay;
        % rx_sig_re = real(singnal_in);
        % rx_sig_im = imag(singnal_in);
        % mult_fac = double(intmax("int16"))/80;%multiply factor
        % norm_cof = max(abs([rx_sig_re;rx_sig_im]));%normalise
        % sig_re = mult_fac*rx_sig_re/norm_cof;
        % sig_im = mult_fac*rx_sig_im/norm_cof;
        % 
        % % input variable to detector
        % sig_re = int16(sig_re);
        % sig_im = int16(sig_im);
        % win_in = int16(win_in);

        % call detector
        [event, event_idx, clib_delay, db_corr, thresh]  = det(cc_signal_delay, win_in, thresh_mod);
   
        % % 
        % close all;
        % hold on
        % plot(db_corr/10e8)
        % plot(event)
        % plot(win_in)
        % plot(10*thresh/10e8)

        if sum(event)>0 %Data valid
            [~,valid_index] = find(event ==1);
            Corr_max_idx = event_idx(valid_index); % find corr maxed index of each data valid block
            orig_corr_max_idx = delay +3800 + 40; % original corr max index
            [~,first_fr_idx] = find(Corr_max_idx==orig_corr_max_idx);
            if ~isempty(first_fr_idx)
                if first_fr_idx == 1
                    falseAlarm_cnt = 0;% false alarm counter
                    frameFoundFl = 1; % success full frame detection flag
                else
                    falseAlarm_cnt = first_fr_idx-1;
                    frameFoundFl = 0;
                end 
                missed_burFl = 0;% no event flag
            else
                falseAlarm_cnt = sum(first_fr_idx);
                frameFoundFl = 0;
                missed_burFl = 1;
            end
        else
            falseAlarm_cnt = 0;
            frameFoundFl = 0;
            missed_burFl = 1;
        end
        div_frameFound = div_frameFound + frameFoundFl;
        div_falseAlarm = div_falseAlarm + falseAlarm_cnt;
        div_missed_bur = div_missed_bur + missed_burFl;
        delete(det);
        if falseAlarm_cnt>0
            %disp(falseAlarm_cnt);
        end
    end
    
    disp("Div "+ id +"| frameFound = "+ div_frameFound + "| falseAlarm = "+ div_falseAlarm + "| missed_br = "+ div_missed_bur );
    frameFound = frameFound + div_frameFound;
    falseAlarm = falseAlarm + div_falseAlarm;
    missed_bur = missed_bur + div_missed_bur;
end
    disp("frameFound "+ frameFound);
    disp("falseAlarm "+ falseAlarm);
    disp("missed_br "+ missed_bur);
    disp("___________________________")
    
    frameFound_ar = [frameFound_ar frameFound ];
    falseAlarm_ar = [falseAlarm_ar falseAlarm];
    missedBur_ar = [missedBur_ar missed_bur];

    save('falseAlarm_saved.mat', 'falseAlarm_ar');
end
fprintf('Task finish: %s\n', (datetime('now')));

Y_axis = 100*(-frameFound_ar+test_num)/test_num;
figure;
plot(ch.snr_vec,Y_axis,'-o');
xlabel("SNR")
ylabel("Lost prob")
save('Y_axis.mat','Y_axis')

figure;
semilogy(ch.snr_vec,Y_axis/100,'-o');
xlabel("SNR")
ylabel("Lost prob Logscale")

figure;
semilogy(ch.snr_vec,falseAlarm_ar/(test_num),'-*');
save('falseAlarm_ar.mat','falseAlarm_ar')
xlabel("SNR")
ylabel("False alarm prob")

% % save file for cpp debugg
% fileID1 = fopen('sig_i.bin','w');
% fwrite(fileID1,sig_im.', 'int16');
% fclose(fileID1);
% fileID = fopen('sig_r.bin','w');
% fwrite(fileID,sig_re.', 'int16');
% fclose(fileID);
% fileID = fopen('win_in.bin','w');
% fwrite(fileID1,win_in.', 'int16');
% fclose(fileID1);
