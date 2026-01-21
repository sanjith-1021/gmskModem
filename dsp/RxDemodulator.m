classdef RxDemodulator < matlab.System

    properties
        gdm = GmskDemapper;
        waveform
        rrcBypass = true;
        samplesPerSymbol = 4;     % must match transmitter GaussianFilter SPS
        gaussSpanSymbols = 8;     % must match transmitter GaussianFilter span
        slicerThreshold = 0;      % hard-decision threshold on demapped phase
        autoChunk = true;         % split long vectors into bursts automatically
    end

    methods
        function obj = RxDemodulator(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods(Access=protected)
        function [outBursts] = stepImpl(obj, inSignal)
            if isempty(obj.waveform)
                error('RxDemodulator:MissingWaveform', ...
                      'waveform must be provided before demodulation.');
            end

            burstSignals = obj.normalizeInput(inSignal);
            outBursts    = cell(1, numel(burstSignals));

            for idx = 1:numel(burstSignals)
                rawSig = burstSignals{idx}(:);

                rxb = TxBurst('waveform', obj.waveform);
                rxb.signal = rawSig;
                rxb.symbVector = rawSig;   % Assign received complex signal

                if ~obj.rrcBypass
                    % If you wire up an RRC filter, apply it here.
                    % rxb.symbVector = obj.rrc(rxb.symbVector);
                end

                % Demap GMSK: fills cumSamples and replaces symbVector with dphi
                obj.gdm(rxb);
                dphi = rxb.symbVector;

                % Downsample to symbol rate and make hard decisions
                [hardBits, ~] = obj.sliceToBits(dphi);
                rxb.bitVector = hardBits;
                rxb.filtrdBitVector = dphi; % expose demapper output for inspection

                % Extract payload bits according to waveform bit map mask
                if ~isempty(obj.waveform.bitMapMask) && ~isempty(hardBits)
                    mask = obj.waveform.bitMapMask;
                    usable = min(numel(mask), numel(hardBits));
                    payloadMask = mask(1:usable) == FieldTypes.PAYLOAD;
                    rxb.pldEncBits = hardBits(1:usable);
                    rxb.pldEncBits = rxb.pldEncBits(payloadMask);
                else
                    rxb.pldEncBits = uint8([]);
                end

                outBursts{idx} = rxb;
            end
        end
    end

    methods(Access=private)
        function bursts = normalizeInput(obj, inSignal)
            % Accept either a raw vector or a cell array of burst vectors.
            if iscell(inSignal)
                bursts = inSignal;
                return;
            end

            flat = inSignal(:);
            if ~obj.autoChunk
                bursts = {flat};
                return;
            end

            samplesPerBurst = obj.expectedSamplesPerBurst();
            if samplesPerBurst <= 0 || numel(flat) <= samplesPerBurst
                bursts = {flat};
                return;
            end

            nFull = floor(numel(flat) / samplesPerBurst);
            bursts = cell(1, max(nFull, 1));
            for k = 1:nFull
                lo = (k-1) * samplesPerBurst + 1;
                hi = k * samplesPerBurst;
                bursts{k} = flat(lo:hi);
            end

            remStart = nFull * samplesPerBurst + 1;
            if remStart <= numel(flat)
                bursts{end + 1} = flat(remStart:end);
            end
        end

        function [bits, sampleIdx] = sliceToBits(obj, dphi)
            numSymbols = obj.waveform.burstBlockLen;
            if isempty(numSymbols) || numSymbols <= 0
                bits = uint8([]);
                sampleIdx = [];
                return;
            end

            startIdx = obj.groupDelaySamples() + 1;
            sampleIdx = startIdx + (0:numSymbols-1) * obj.samplesPerSymbol;
            sampleIdx = sampleIdx(sampleIdx <= numel(dphi));

            if isempty(sampleIdx)
                bits = uint8([]);
                return;
            end

            symSamples = dphi(sampleIdx);
            bits = uint8(symSamples >= obj.slicerThreshold);
        end

        function n = expectedSamplesPerBurst(obj)
            if isempty(obj.waveform) || isempty(obj.waveform.burstBlockLen)
                n = 0;
                return;
            end
            % Tx GaussianFilter length = span*sps + 1; conv adds (len-1) samples.
            filterLen = obj.gaussSpanSymbols * obj.samplesPerSymbol + 1;
            n = obj.waveform.burstBlockLen * obj.samplesPerSymbol + (filterLen - 1);
        end

        function gd = groupDelaySamples(obj)
            % Half of the Gaussian filter length minus 0.5 (integer rounding).
            gd = floor((obj.gaussSpanSymbols * obj.samplesPerSymbol) / 2);
        end
    end
end
