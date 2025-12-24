classdef TurboEncoder < matlab.System
% TurboEncoder — Creonic DVB-RCS2 Turbo Encoder (MATLAB wrapper)
    properties
        libraryName = 'creonic_dvb_rcs2_fec';
    end

    properties
        encCfg   % libstruct('dvb_rcs2_turbo_encode_cfg', ...)
        wf       % Waveform object (user-provided/class defined elsewhere)
    end

    methods
        function obj = TurboEncoder(varargin)
            setProperties(obj, nargin, varargin{:});

            if ~libisloaded(obj.libraryName)
                loadlibrary(obj.libraryName, @ThunkFile_1);
            end

            % Allocate encoder config struct
            obj.encCfg = libstruct('dvb_rcs2_turbo_encode_cfg', ...
                          struct(libstruct('dvb_rcs2_turbo_encode_cfg')));
        end
    end

    methods(Access = protected)
        function encodedBits = stepImpl(obj, blocks)
            %% Waveform & input payload
            obj.wf = Waveform('waveformId', 0);    % Adjust as needed
            infoBits = blocks.pldInfBits(:);       % column vector of 0/1

            %% Configure encoder (waveform/interleaver/rate/size)
            % NOTE: These field names map to the C struct: keep them.
            obj.encCfg.waveform_id = 0;            % Use 0 unless your lib needs a WF id
            obj.encCfg.interl_p    = obj.wf.P;
            obj.encCfg.interl_q0   = obj.wf.Q0;
            obj.encCfg.interl_q1   = obj.wf.Q1;
            obj.encCfg.interl_q2   = obj.wf.Q2;
            obj.encCfg.interl_q3   = obj.wf.Q3;

            obj.encCfg.code_rate  = double(obj.wf.codeRate);
            obj.encCfg.block_size  = double(obj.wf.encInpBlockBytes);
            obj.encCfg.dump_files  = 0;

            %% Derive sizes
            numCodeBlocks = round(obj.wf.pldLenInfBytes / obj.wf.encInpBlockBytes);
            inBitsPerBlock  = obj.wf.encInpBlockBytes * 8;
            outBitsPerBlock = obj.wf.pldLenEncBits;

            %% (Optional) bit-lane reorder to match FPGA packing made explicit via helpers.
            turboInBits = reorderBits32xForFpga(infoBits);

            %% Encode per code block
            codedConcatenated = zeros(1, outBitsPerBlock * numCodeBlocks);
            for blk = 1:numCodeBlocks
                lo = 1 + (blk-1) * inBitsPerBlock;
                hi = blk     * inBitsPerBlock;

                % Library expects uint32 array of 0/1 elements
                srcBits   = uint32(turboInBits(lo:hi).');
                pSrcBits  = libpointer('uint32Ptr', srcBits);
                pEncBits  = libpointer('uint32Ptr');       % will be allocated by the lib
                pEncSize  = libpointer('uint32Ptr', 1);

                ret = calllib(obj.libraryName, ...
                    'dvb_rcs2_turbo_encode', ...
                    pSrcBits, inBitsPerBlock, ...
                    pEncBits, pEncSize, ...
                    obj.encCfg);

                if ret < 0
                    error('dvb_rcs2_turbo_encode failed (ret=%d).', ret);
                end

                % Read back encoded bits
                setdatatype(pEncBits, 'uint32Ptr', 1, pEncSize.Value);
                codedConcatenated(1+(blk-1)*outBitsPerBlock : blk*outBitsPerBlock) = pEncBits.Value;
            end

            %% undo reorder to byte/bit orientation you expect downstream
            encodedBitsFpga = codedConcatenated(:);
            encodedBitsFpga = twoRowFlip(encodedBitsFpga);       % preserves your 2x reshape+flip

            % encodedBitsFpga = reorderBits32xFromFpga(encodedBitsFpga);

            %% Final pad (as in your code)
            if obj.wf.pldBitPad > 0
                encodedBits = [encodedBitsFpga; zeros(obj.wf.pldBitPad, 1)];
            else
                encodedBits = encodedBitsFpga;
            end
            blocks.pldEncBits = encodedBits;

            % % % (Optional) compare with captured AXI stream (kept but commented)
            % S = read_axi_stream_csv('2_axis_gmsk_mod_fec_encoder_output0.csv');
            % rxBits = double(S.bits);
            % fprintf('mismatch = %d\n', sum(encodedBits ~= rxBits));
        end
    end
end

%% =======================
%% Helpers (local functions)
%% =======================

function outBits = reorderBits32xForFpga(inBits)
% Matches your original:
%   - pad to multiple of 32
%   - reshape to [32 x W], flip rows, linearize
%   - remove the 32-bit pad added
    inBits = inBits(:);
    rem32  = mod(numel(inBits), 32);
    if rem32 ~= 0
        inBits = [inBits; zeros(32 - rem32, 1)];    % pad with zeros (not 1000)
    end

    M = reshape(inBits, 32, []);
    M = flip(M, 1);
    tmp = M(:);

    if rem32 ~= 0
        % Remove the extra 32 we just added, but keep original remainder
        tmp = [tmp(1:end-32); tmp(end-32 + rem32 + 1:end)];
    end

    % second 2x flip stage you had
    % outBits = twoRowFlip(tmp);
    outBits = (tmp);
end

function outBits = reorderBits32xFromFpga(inBits)
% Reverse of the 32x packing (mirrors your second block).
% Your original had the same 32x flip logic after the encode path;
% we preserve it as a symmetric operation.
    inBits = inBits(:);
    rem32  = mod(numel(inBits), 32);
    if rem32 ~= 0
        inBits = [inBits; zeros(32 - rem32, 1)];
    end

    M = reshape(inBits, 32, []);
    M = flip(M, 1);
    tmp = M(:);

    if rem32 ~= 0
        tmp = [tmp(1:end-32); tmp(end-32 + rem32 + 1:end)];
    end

    outBits = tmp;
end

function y = twoRowFlip(x)
% Your original:
%   X -> reshape(2, []), flip rows, vectorize
    X = reshape(x, 2, []);
    X = flip(X, 1);
    y = X(:);
end
