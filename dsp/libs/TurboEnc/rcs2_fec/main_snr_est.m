%An SNR estimator for M-PSK signals that uses 2nd (M2) and 4th (M4) order moments. 
% Reference: D. R. Pauluzzi and N. C. Beaulieu, 
% "A comparison of SNR estimation techniques for the AWGN channel," 
function main_snr_est
clc 
clear all;
close all;
% Generate data. 
M = [2 4 8]; % Alphabet size 
Pd = 30000; % Length of data 

num_runs = 1;
for run_index = 1:num_runs
    for m_index = 1:length(M)
        k = log2(M(m_index)); % Number of bits per symbol
        xin = randi([0 1],Pd,1); % Random binary data stream
        xin = reshape(xin, length(xin)/k, k); % Reshape data into binary M-tuples
        xsym = bi2de(xin);                    % Convert to integers
        sig = pskmod(xsym,M(m_index));
        snr_theory = 0:1:20; % Theoretical value of SNR
        
        for a=1:length(snr_theory)
            rxsig = awgn(sig,snr_theory(a), 'measured');
            %snr_est_M2M4{m_index}(a) = snr_est(rxsig);
            snr_est_M2M4{m_index}(a) = svr_estimator(rxsig);
        end
        err{m_index}(run_index) = mean((snr_theory - snr_est_M2M4{m_index}).^2);
        
    end
end

for m_index = 1:length(M)
    err{m_index}
end

end

function snrdb_est = snr_est(s)
    M2 = mean(abs(s).*abs(s));
    M4 = mean(abs(s).*abs(s).*abs(s).*abs(s));
    snr_hat = sqrt(2*M2*M2 - M4) / (M2 - sqrt(2*M2*M2 - M4));
    snrdb_est =  10.0 * log10(snr_hat);
end  

function SNR = svr_estimator(buffer)
    N = length(buffer);
    ssum = 0;
    msum = 0;
    for i= 1: N-1
        ssum = ssum + (abs(buffer(i+1)).^2)*(abs(buffer(i)).^2);
        msum = msum + (abs(buffer(i+1)).^4);
    end
    savg = ssum/(N-1);
    mavg = msum/(N-1);
    beta = savg / (mavg - savg);
    snr_rat = ((beta - 1) + sqrt(beta*(beta-1)));
    SNR = 10.0*log10(snr_rat);

end
