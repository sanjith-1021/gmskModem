classdef TxBurst < matlab.System   
    properties
        waveform
        pldInfBits
        pldEncBits
        pldIlvBits
        bitVector
        filtrdBitVector
        symbVector
        signal
    end

    methods
        function obj = TxBurst(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end
end

