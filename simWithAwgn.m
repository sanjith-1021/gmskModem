function [ccSig, txb] = simWithAwgn(fs, symbRate, wf, txm, rxd, n)
    for i = 1:n
        % Source of information
        txb{i} = TxBurst('waveform',wf);
        frameSize = [wf.pldLenInfBytes * 8 1];
        infBlocks = randi([0,1],frameSize); % Generate binary data
        txb{i}.pldInfBits = infBlocks;
    
        txb{i}.pldEncBits = [txb{1}.pldInfBits; txb{1}.pldInfBits];
        
    end

    % MOD_TX, CC
    [ccSig] = txm(txb);
        
end

