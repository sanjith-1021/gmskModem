warning('off','all') 
% All rights reserved.

% restore default matlab path
restoredefaultpath;

% cd dsp/libs/ATAN/
% make_cordic_atan_mex
% cd ../../../

% Adding recursively all subdirectories
addpath(fliplr(regexprep(fliplr(genpath('.')),...
  [pathsep '[Ss][Vv][Cc].*?\.'], '')));