function logInt32StreamToCSV(dataVector, filename)
% logInt16StreamToCSV Logs a vector of int16 data to CSV with TDATA, TVALID, TLAST
%
% Usage:
%   logInt16StreamToCSV(dataVector, 'output.csv')
%
% Inputs:
%   dataVector - Vector of signed integers (e.g., int16 or double)
%   filename   - Name of the CSV file to write

    % Ensure it's a column vector
    dataVector = dataVector(:);

    % Optionally enforce int16 range
    % if any(dataVector < -32768 | dataVector > 32767)
    %     error('Values exceed int16 range (-32768 to 32767).');
    % end

    % Convert to int32 for clarity/storage
    TDATA = int32(dataVector);

    N = length(TDATA);

    % Combine into table
    logTable = table(TDATA);

    % Write to CSV
    writetable(logTable, filename);

    fprintf('Logged %d int16 samples to %s with TDATA.\n', N, filename);
end
