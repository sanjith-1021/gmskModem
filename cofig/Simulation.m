classdef Simulation < matlab.System
    properties
        testName = '';
        rrcBypass = 0;
    end

    methods
        function obj = Simulation(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end
end
