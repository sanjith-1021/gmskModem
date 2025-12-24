classdef Link < matlab.System
    properties
        symbRate = 1e6;
        rollOff = 0.2;
    end

    methods
        function obj = Link(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end
end
