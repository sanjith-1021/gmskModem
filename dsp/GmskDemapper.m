classdef GmskDemapper < matlab.System
    % GMSK demapper using CORDIC ATAN phase estimation
    % Steps:
    % 1) Estimate instantaneous phase via cordic_atan_mex (18-bit, 15 frac)
    % 2) Unwrap phase to obtain cumulative phase trajectory
    % 3) Differentiate unwrapped phase to recover symbol sequence

    methods
        function obj = GmskDemapper(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods(Access=protected)
        function setupImpl(~)
            % No setup required
        end

        function stepImpl(~, burst)
            % Input:  burst.symbVector - complex baseband (Q15 packed as int values)
            % Output: burst.phase18        - fixed-point phase (18-bit with 15 fractional)
            %         burst.phaseRad       - phase in radians
            %         burst.phaseUnwrapped - unwrapped phase (radians)
            %         burst.symbVector     - recovered symbol sequence (diff of unwrapped phase)

            validateattributes(burst.symbVector, {'numeric'}, {'vector', 'nonempty'});

            rx = burst.symbVector(:); % ensure column

            % Accumulate received samples (cumulative sum) and expose
            burst.cumSamples = cumsum(rx);

            % The mapper produced Q15 I/Q as int16 stored in double.
            % CORDIC expects cartin(1,16,14). Convert: Q15 -> Q14 by dividing by 2.
            cartin_q14 = double(rx) / 2;  % complex double, scaled to Q14 range

            if exist('cordic_atan_mex', 'file') == 3
                phase18 = cordic_atan_mex(cartin_q14);
                phaseRad = phase18 ./ 2^15;
            else
                % Fallback to MATLAB atan2 when MEX is unavailable (e.g., Windows build missing).
                phaseRad = atan2(imag(cartin_q14), real(cartin_q14));
                phase18 = int32(round(phaseRad .* 2^15));
            end
            phaseUnwrapped = unwrap(phaseRad);
            dphi = [phaseUnwrapped(1); diff(phaseUnwrapped)];

            burst.symbVector     = dphi; % recovered symbol sequence (radians/sample)
        end
    end
end
