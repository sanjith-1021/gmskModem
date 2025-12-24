function writeComplexVectorAsIntToCSV(vec, filename)
% writeComplexVectorAsIntToCSV Writes real & imaginary parts of a complex vector as integers to a CSV file

    % Convert real and imag parts to int16 after rounding
    I = int16(round(real(vec)));
    Q = int16(round(imag(vec)));

    % Generate TLast column (last element = 1, rest = 0)
    TLast = zeros(length(vec), 1);
    if ~isempty(vec)
        TLast(end) = 1;
    end

    % Create table
    T = table(I(:), Q(:), TLast, ...
              'VariableNames', {'I', 'Q', 'TLast'});

    % Write to CSV
    writetable(T, filename);

    fprintf('Data saved to CSV file: %s\n', filename);
end
