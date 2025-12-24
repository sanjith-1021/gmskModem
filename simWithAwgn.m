function txb = simWithAwgn(fs, symbRate, wf, txm, rxd, n)

    % Source of information
    txb{1} = TxBurst('waveform',wf);
    frameSize = [wf.pldLenInfBytes * 8 1];
    rng(123);
    infBlocks = randi([0,1],frameSize); % Generate binary data
    txb{1}.pldInfBits = infBlocks;

    txb{1}.pldEncBits = [txb{1}.pldInfBits; txb{1}.pldInfBits];
    
    % MOD_TX, CC
    [cc_signal] = txm(txb);


    
end

