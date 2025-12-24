#include "mex.h"
#include "matrix.h"

// Xilinx headers
#include "cordic_v6_0_bitacc_cmodel.h"

// Define the MEX gateway function
void mexFunction(int nlhs, mxArray* plhs[], int nrhs, const mxArray* prhs[])
{
    // Step 1: Validate input
    if (nrhs != 1 || !mxIsComplex(prhs[0]) || !mxIsDouble(prhs[0]) || mxIsEmpty(prhs[0])) {
        mexErrMsgIdAndTxt("cordic_atan_mex:validateInput", "Input must be a non-empty complex double vector.");
    }

    mwSize num_elements = mxGetNumberOfElements(prhs[0]);


    // Step 2: Create input structure: xip_array_complex
	xip_array_complex* cartin = xip_array_complex_create();
	if (!cartin) {
		mexErrMsgIdAndTxt("cordic_atan_mex:createInput", "Failed to create xip_array_complex.");
	}

	// Reserve memory for data and dimensions
    if (xip_array_complex_reserve_data(cartin, num_elements) != XIP_STATUS_OK ||
        xip_array_complex_reserve_dim(cartin, 1) != XIP_STATUS_OK) {
        xip_array_complex_destroy(cartin);
        mexErrMsgIdAndTxt("cordic_atan_mex:reserveFailed", "Failed to reserve data or dimensions.");
    }
	
	cartin->dim_size = 1;
	cartin->dim[0] = num_elements;
	cartin->data_size = num_elements;
	
	// Copy MATLAB input data into xip_complex array
	double* real_ptr = mxGetPr(prhs[0]);
	double* imag_ptr = mxGetPi(prhs[0]);
	
	for (mwSize i = 0; i < num_elements; ++i) {
        xip_complex val;
        val.re = real_ptr[i];
        val.im = imag_ptr[i];
        if (xip_cordic_v6_0_xip_array_complex_set_data(cartin, val, i) != XIP_STATUS_OK) {
            xip_array_complex_destroy(cartin);
			mexErrMsgIdAndTxt("cordic_atan_mex:set_data", "Failed to set input data at index");
        }
    }


    // Step 3: Create xip_array_real* phaseout output structure ---
    xip_array_real* phaseout = xip_array_real_create();
    if (!phaseout) {
        xip_array_complex_destroy(cartin);
        mexErrMsgIdAndTxt("cordic_atan_mex:phaseoutCreate", "Failed to create xip_array_real.");
    }

    if (xip_array_real_reserve_data(phaseout, num_elements) != XIP_STATUS_OK ||
        xip_array_real_reserve_dim(phaseout, 1) != XIP_STATUS_OK) {
        xip_array_complex_destroy(cartin);
        xip_array_real_destroy(phaseout);
        mexErrMsgIdAndTxt("cordic_atan_mex:phaseoutReserve", "Failed to reserve data/dim for phaseout.");
    }

    phaseout->dim_size = 1;
    phaseout->dim[0] = num_elements;
    phaseout->data_size = num_elements;
	
    // Step 4: Create and configure CORDIC instance ---
    xip_cordic_v6_0_config config;
    xip_cordic_v6_0_default_config(&config);
	//  name: 'Default configuration'
    //  CordicFunction: 0
    //  CoarseRotate: 1
    //  DataFormat: 0
    //  PhaseFormat: 0
    //  InputWidth: 16
    //  OutputWidth: 16
    //  Iterations: 0
    //  Precision: 0
    //  RoundMode: 0
    //  ScaleComp: 0
    //  debug: 1
	
    // Refer 'cordic_v6_0_bitacc_cmodel.h' file for Core Specific Constants
	config.name             = "PhaseEstCfg";
    config.CordicFunction   = XIP_CORDIC_V6_0_F_ATAN;  
    config.OutputWidth      = 18;   

    // Step 5: Create the CORDIC model object
    xip_cordic_v6_0* cordic = xip_cordic_v6_0_create(&config, nullptr, nullptr);
    if (!cordic) {
        xip_array_complex_destroy(cartin);
        xip_array_real_destroy(phaseout);
		mexErrMsgIdAndTxt("cordic_atan_mex:creationError", "CORDIC object creation failed.");
    }

    // Step 6: Call the function
    xip_status status = xip_cordic_v6_0_atan(cordic, cartin, phaseout, num_elements);
    if (status != XIP_STATUS_OK) {
        xip_cordic_v6_0_destroy(cordic);
		xip_array_complex_destroy(cartin);
        xip_array_real_destroy(phaseout);
        mexErrMsgIdAndTxt("cordic_atan_mex:cordicCallFailed", "CORDIC ATAN function failed.");
    }

    // Step 7: Create MATLAB output
    plhs[0] = mxCreateDoubleMatrix(num_elements, 1, mxREAL);
    double* outData = mxGetPr(plhs[0]);
    for (mwSize i = 0; i < num_elements; ++i) {
        outData[i] = phaseout->data[i];
    }

    // Step 8: Cleanup
    xip_cordic_v6_0_destroy(cordic);
    xip_array_complex_destroy(cartin);
    xip_array_real_destroy(phaseout);
}
