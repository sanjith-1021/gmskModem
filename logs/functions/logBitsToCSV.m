function logBitsToCSV(inp_vec, filename)
    % Ensure input is a row vector
    inp_vec = inp_vec(:).';

    % Store original length before padding
    originalLength = length(inp_vec);

    % Pad to make length a multiple of 32 bits
    padLength = mod(32 - mod(originalLength, 32), 32);
    inp_vec = [inp_vec, zeros(1, padLength)];

    % Reshape into 32-bit words
    words = reshape(inp_vec, 32, []).';  % Each row = 1 word (32 bits)

    % Reverse bit order in each word (to make first bit as LSB)
    words = fliplr(words);

    % Convert each 32-bit word to an 8-character hex string
    numWords = size(words, 1);
    hexData = strings(numWords, 1);
    for i = 1:numWords
        wordStr = erase(num2str(words(i, :)), ' ');  % Convert to binary string
        wordDec = bin2dec(wordStr);                  % Convert binary to decimal
        hexData(i) = upper(dec2hex(wordDec, 8));     % Convert to 8-digit hex
    end

    % Generate TKEEP: hex string representation
    tkeep = strings(numWords, 1);  % Pre-allocate as string array
    for i = 1:numWords
        if i ~= numWords || padLength == 0
            tkeep(i) = 'F';  % All 4 bytes valid
        else
            validBitsLastWord = 32 - padLength;
            validBytes = ceil(validBitsLastWord / 8);
            tkeepMask = 2^validBytes - 1;
            tkeep(i) = upper(dec2hex(tkeepMask));
        end
    end

    % Generate TLAST (last word only)
    tlast = zeros(numWords, 1);
    tlast(end) = 1;

    % Create table
    T = table(hexData, tkeep, tlast, ...
              'VariableNames', {'TDATA', 'TKEEP', 'TLAST'});

    % Write to CSV
    writetable(T, filename);
end
