% Copyright (c) 2020, Digital 14
% All rights reserved.

classdef RrcFilter < matlab.System

  properties
    % Following RRC filter is generated for the Roll-off 5%, 20%, 35%
    coeff_flp = [load('rrc_coeff_5_percent.mat').coeff;  ...
                load('rrc_coeff_20_percent.mat').coeff; ...
                load('rrc_coeff_35_percent.mat').coeff];
    coeff_fxp = (2^15) * [load('rrc_coeff_5_percent.mat').coeff;  ...
                load('rrc_coeff_20_percent.mat').coeff; ...
                load('rrc_coeff_35_percent.mat').coeff];  
   
    roll_off = 0.05;
    en_upsample = 0;
    bypass  = 0;
    fixed_point = 1;
    coeff_fracwidth = 15;
    input_fracwidth = 15;
    bitwidth = 32;
    rrc_filt_order = 40;
  end
  properties (SetAccess = private)
      maxvalue;
      minvalue;
  end
  properties(Dependent)
    coeff_num
  end

  methods
    function obj = RrcFilter(varargin)
        setProperties(obj, nargin, varargin{:});
    end

    function cl = get.coeff_num(obj)
        if obj.fixed_point
            cl = length(obj.coeff_fxp);
        else
            cl = length(obj.coeff_flp);
        end
    end

  end

  methods(Access=protected)
  function signal_out = stepImpl(obj, signal)
      if isa(signal,'burst')
        signal_int = signal.const_vector;
      else
        signal_int = signal;
      end
      if isa(signal,'rx_burst')
        signal_int = signal.signal;
      end
      
      if(obj.en_upsample ==1)
        signal_int = 2*upsample(signal_int, 2);
      end
      if isreal(signal_int)
         if obj.fixed_point == 1
             if obj.roll_off == 0.05
                signal_int = filter_fxp(obj.coeff_fxp(1,:),signal_int,obj.bitwidth, ...
                    obj.input_fracwidth,obj.coeff_fracwidth); 
             elseif obj.roll_off == 0.20
                signal_int = filter_fxp(obj.coeff_fxp(2,:),signal_int,obj.bitwidth, ...
                    obj.input_fracwidth,obj.coeff_fracwidth);
             elseif obj.roll_off == 0.35
                 signal_int = filter_fxp(obj.coeff_fxp(3,:),signal_int,obj.bitwidth, ...
                     obj.input_fracwidth,obj.coeff_fracwidth);
             else
                 errror("RRC roll-off not supported");
             end
         else
             if obj.roll_off == 0.05
               signal_int = conv(signal_int, obj.coeff_flp(1,:));
             elseif obj.roll_off == 0.20
               signal_int = conv(signal_int, obj.coeff_flp(2,:));
             elseif obj.roll_off == 0.35
               signal_int = conv(signal_int, obj.coeff_flp(3,:));
             else
                 errror("RRC roll-off not supported");
             end
         end
      else
         if obj.fixed_point == 1
             if obj.roll_off == 0.05
                signal_int = filter_fxp(obj.coeff_flp(1,:),signal_int,obj.bitwidth, ...
                    obj.input_fracwidth,obj.coeff_fracwidth); 
             elseif obj.roll_off == 0.20
                signal_int = filter_fxp(obj.coeff_flp(2,:),signal_int,obj.bitwidth, ...
                    obj.input_fracwidth,obj.coeff_fracwidth);
             elseif obj.roll_off == 0.35
                 signal_int = filter_fxp(obj.coeff_flp(3,:),signal_int,obj.bitwidth, ...
                     obj.input_fracwidth,obj.coeff_fracwidth);
             else
                 errror("RRC roll-off not supported");
             end
         else
             if obj.roll_off == 0.05
                 signal_int = conv(real(signal_int), obj.coeff_flp(1,:)) +...
                1i * conv(imag(signal_int), obj.coeff_flp(1,:));
             elseif obj.roll_off == 0.20
               signal_int = conv(real(signal_int), obj.coeff_flp(2,:)) +...
                1i * conv(imag(signal_int), obj.coeff_flp(2,:));
             elseif obj.roll_off == 0.35
                 signal_int = conv(real(signal_int), obj.coeff_flp(3,:)) +...
                1i * conv(imag(signal_int), obj.coeff_flp(3,:));
             else
                 errror("RRC roll-off not supported");
             end
        end

     end
      signal_out = signal_int;
      if isa(signal,'burst') || isa(signal,'rx_burst')
        signal.signal = signal_int;
      end
      
      if obj.bypass ==1
          signal_out = signal;
      end
          
  end
  end
end

function filter_out = filter_fxp(coeff, signal,a,b,c)
    fxp = FixedPoint;
    % Input signal: round and saturate
    % fxp(bitwidth,input_fracwidth);
    fxp(32,16);
    bits.in.bitwidth = 32;
    bits.in.fracwidth = 16;

    signal_re = round_saturate(fxp, real(signal), bits.in);
    signal_im = round_saturate(fxp, imag(signal), bits.in);
    coeff_fp = round_saturate(fxp, coeff, bits.in);
    % fracwidth  = input_fracwidth + coeff_fracwidth;

    if isreal(signal)
        filter_out = conv(signal,coeff);
    else
        % Filter
        filter_out = complex(conv(signal_re,coeff), conv(signal_im,coeff_fp));
    end
end
