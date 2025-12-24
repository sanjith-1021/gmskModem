//
//  Copyright (C) 2014 Creonic GmbH
//
//  This file is part of the Creonic simulation environment (CSE)
//  for communication systems.
//
/// \file
/// \brief  Header file for the channel encoder and decoder C function of the DVB-RCS2 standard
/// \author Matthias Alles
/// \date   2014/03/17
//

#ifndef CREONIC_DVB_RCS2_FEC_H_
#define CREONIC_DVB_RCS2_FEC_H_

#ifdef _WIN32
#define DllImport   __declspec( dllimport )
#define DllExport   __declspec( dllexport )
#else
#define DllExport
#endif

#ifdef __cplusplus
extern "C" {
#endif

DllExport typedef struct
{
	unsigned int waveform_id; //!< Pre-defined waveform IDs
	unsigned int block_size;  //!< Number of information (payload) bytes, if waveform_id = 0
	unsigned int code_rate;   //!< Select code rate, if waveform_id = 0
	unsigned int interl_p;    //!< Interleaver parameter  P, if waveform_id = 0
	unsigned int interl_q0;   //!< Interleaver parameter Q0, if waveform_id = 0
	unsigned int interl_q1;   //!< Interleaver parameter Q1, if waveform_id = 0
	unsigned int interl_q2;   //!< Interleaver parameter Q2, if waveform_id = 0
	unsigned int interl_q3;   //!< Interleaver parameter Q3, if waveform_id = 0
	unsigned int dump_files;  //!< 1: Dump input/output vectors for VHDL testbench, 0: Don't dump

} dvb_rcs2_turbo_encode_cfg;


DllExport typedef struct
{
	dvb_rcs2_turbo_encode_cfg enc_cfg;              //!< Configuration set used by the encoder
	unsigned int              num_half_iterations;  //!< Number of decoder's half iterations
	unsigned int              throughput;           //!< Throughput option of IP core
	unsigned int              bw_chv;               //!< Bit width of input channel value
	unsigned int              dump_files;           //!< 1: Dump input/output vectors for VHDL testbench, 0: Don't dump

} dvb_rcs2_turbo_decode_cfg;


DllExport typedef struct
{
	unsigned int waveform_id; //!< Pre-defined waveform IDs
	unsigned int crf;         //!< Channel reliability factor
	unsigned int bw_chv;      //!< Bit width of output channel value, e.g. 6 or 7
	unsigned int bw_chv_fract;//!< Fractional bits of output channel value, e.g. 2 or 3
	unsigned int mapping;     //!< Mapping: 0: BPSK, 1: QPSK, 2: 8-PSK, 3: 16-QAM, used if waveform_id = 0
	unsigned int dump_files;  //!< 1: Dump input/output vectors for VHDL testbench, 0: Don't dump
} dvb_rcs2_demapper_cfg;

/// Statistical information data structure to store the data from the DVB-S2X FEC decoder function.
DllExport typedef struct
{
	unsigned int ber_estimate;  ///< Number of payload bits that flipped during turbo decoding.
} dvb_rcs2_turbo_decode_info;



DllExport int dvb_rcs2_turbo_encode(unsigned int*  input_bits,
                                    unsigned int   input_bits_size,
                                    unsigned int** output_bits,
                                    unsigned int*  output_bits_size,
                                    dvb_rcs2_turbo_encode_cfg* cfg);

DllExport int dvb_rcs2_turbo_decode(         int*  input,
                                    unsigned int   input_size,
                                    unsigned int** output_bits,
                                    unsigned int*  output_bits_size,
                                    dvb_rcs2_turbo_decode_cfg*  cfg,
                                    dvb_rcs2_turbo_decode_info* info);

DllExport int dvb_rcs2_demapper(         int*  input_i,
                                         int*  input_q,
                                unsigned int   input_iq_size,
                                         int** output_llrs,
                                unsigned int*  output_llrs_size,
                                dvb_rcs2_demapper_cfg* cfg);

DllExport int dvb_rcs2_turbo_payload_bits(dvb_rcs2_turbo_encode_cfg* cfg);

#ifdef __cplusplus
}
#endif

#endif
