% Copyright (c) 2020, Digital 14
% All rights reserved.

classdef RxDetector_test < matlab.System

  properties
    % Corresponds to "SYMB_EXTR" block in design document  
    symb_extr = SymbExtr;
    % Corresponds to "SYMB_GEN" block in design document  
    symb_gen = SymGen('interp_en', 0,'bypass',0);
    dtct = RxDetector('bypass',0);
    % Corresponds to "RRC_RX" block in design document
    rrc_rx = RrcFilter('en_upsample', 0, 'bypass', 0);
    % freqest, phest combinely corresponds to CARR_EST Block in design
    % document
    freqest = FreqEst('FFT_mode', 0,'fixed_point',0, 'bypass' , 0);
    phest = PhaseEst('bypass' , 0);
    hdr_recovery = HeaderRecovery('bypass' , 0);
    rxd_waveform;
    fixed_point = 0;
    rrc_bypass;
    default_waveform_id = 2;
    display_on = 0;
    coarse_freq_est;
    fine_freq_est;
  end
  
  methods
    function obj = RxDetector_test(varargin)
        setProperties(obj, nargin, varargin{:});
   end
  end

 methods(Access=protected)
    function OutBursts = stepImpl(obj)
    end
  end
  
end