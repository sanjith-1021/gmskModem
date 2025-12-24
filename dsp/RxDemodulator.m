classdef RxDemodulator < matlab.System

    properties
        gdm = GmskDemapper;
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
    function [outBursts] = stepImpl(obj, inSignal)
        rxb = 



  end
  end
end