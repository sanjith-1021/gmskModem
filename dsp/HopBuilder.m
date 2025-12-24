classdef HopBuilder < matlab.System
  methods
    function obj = HopBuilder(varargin)
        setProperties(obj, nargin, varargin{:});
    end
  end

  methods(Access=protected)
  function stepImpl(obj, burst)
      wf = burst.waveform;
      prmbSeq = wf.prmbSeq;
      trngSeq = wf.trngSeq;

      %Burst generation based on the SYMBOL MAPPING MASK
      bitVector = zeros(1, wf.burstBlockLen);
      bitVector(wf.bitMapMask == FieldTypes.PREAMBLE) = prmbSeq;
      bitVector(wf.bitMapMask == FieldTypes.TRNGSEQ) = trngSeq;
      bitVector(wf.bitMapMask == FieldTypes.PAYLOAD) = burst.pldEncBits;
      
      burst.bitVector = bitVector;

  end
end
end
