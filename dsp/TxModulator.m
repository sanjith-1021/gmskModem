classdef TxModulator < matlab.System

  properties
    hb = HopBuilder;
    gf = GaussianFilter;
    gm = GmskMapper;
    enc = TurboEncoder;
    % rrc = RrcFilter; 
    waveform
    rrcBypass
  end

  methods
    function obj = TxModulator(varargin)
        setProperties(obj, nargin, varargin{:});
        % set(obj.rrc, 'bypass', obj.rrcBypass);
    end
  end

  methods(Access=protected)
  function [signal_out] = stepImpl(obj, blocks)

    % long vector for continous carrier
    signalSize = obj.getCcSigSize(blocks);
    signal_out = [];

    for i = 1:length(blocks)
      obj.enc(blocks{i});
      obj.hb(blocks{i});
      obj.enc(blocks{i});
      obj.gf(blocks{i});
      obj.gm(blocks{i});
      signal_out = [signal_out, blocks{i}.symbVector];
      % obj.rrc(blocks{i});
    end

    % flat out blocks
  end
  end

  methods
  % Get summ of all block size
  function sigSizeNum = getCcSigSize(obj,blocks) 
    sigSizeNum = 0;
    for i = 1:length(blocks)
        sigSizeNum = sigSizeNum + blocks{i}.waveform.burstBlockLen*obj.gf.SPS;
    end
  end
  end
end