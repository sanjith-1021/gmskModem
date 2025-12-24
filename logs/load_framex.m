% Set up
folder = 'logs';
filePrefix = 'gmsk_mod_output';
fileExt = '.csv';

% Find all matching files
files = dir(fullfile(folder, [filePrefix, '*', fileExt]));

% Initialize structure
x = struct();

for k = 1:length(files)
    filename = fullfile(folder, files(k).name);
    data = readmatrix(filename);

    % Form complex samples
    real_samples = data(:,1);
    imag_samples = data(:,2);
    xk = complex(real_samples, imag_samples);

    % Create field in struct: x.x1, x.x2, ...
    varName = sprintf('x%d', k);
    x.(varName) = xk;

    fprintf('Loaded %s into x.%s\n', files(k).name, varName);
end

fields = fieldnames(x);

for k = 1:numel(fields)
    % Extract the data from the struct
    data = x.(fields{k});

    % Create workspace variable name x1, x2, ...
    eval(sprintf('%s = data;', fields{k}));

    fprintf('Created variable %s\n', fields{k});
end


% Example access
% plot(real(x.x1)); hold on; plot(imag(x.x1));


% % Quick check for first file (or whichever you want)
% disp(['Number of samples in file1: ', num2str(length(x{1}))]);
% % Example plot for first file:
% figure;
% plot(real(x{1}));
% hold on;
% plot(imag(x{1}));
% legend('Real','Imag');
% title('Imported Complex Samples – File 1');
% 
% 
% %% Import .csv with real, imag, tlast
% filename = 'logs/gmsk_mod_output0.csv';   % <-- change to your file name
% 
% % Read the data
% data = readmatrix(filename);
% 
% % Extract columns
% real_samples = data(:,1);
% imag_samples = data(:,2);
% % tlast = data(:,3);    % ignored
% 
% % Form complex samples
% x0 = complex(real_samples, imag_samples);

%% Quick check
disp(['Number of samples: ', num2str(length(x))]);
%plot(real(x)); hold on; plot(imag(x));
%legend('Real','Imag');
%title('Imported Complex Samples');