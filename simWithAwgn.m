function txb = simWithAwgn(fs, symbRate, wf, txm, rxd, n)

    % Source of information
    txb{1} = TxBurst('waveform',wf);
    frameSize = [wf.pldLenInfBytes * 8 1];
    rng(123);
    
    S = read_axi_stream_csv('waveform_1');% load fpga sample data
    infBlocks = S.bits;
    % infBlocks = randi([0,1],frameSize); % Generate binary data

    txb{1}.pldInfBits = infBlocks;
    % MOD_TX, CC
    [cc_signal] = txm(txb);

    rxBits = rxd(cc_signal);

    
end

