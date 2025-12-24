function cc_rx_signal = apply_channel(cc_signal, esn0, channel, wf)

    snr_db = esn0 + 10*log10(wf.pld_map.get_bits()) - ...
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

end