classdef Metadata < matlab.System
    properties
        % TX metadata
        txPayloadSize = 0;
        txWaveformId = 0
    end

    methods
        function obj = Metadata(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end
end
