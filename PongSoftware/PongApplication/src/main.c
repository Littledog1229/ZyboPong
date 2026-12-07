#include <stdint.h>
#include <stdlib.h>
#include <xgpio_l.h>
#include <xil_exception.h>
#include <xstatus.h>

#include "xparameters.h"
#include "xil_io.h"
#include "xscugic.h"
#include "xplatform_info.h"
#include "xgpio.h"

#define F2P_V_SYNC_INTERRUPT_ID (61)

#define SCREEN_SIZE_X (1280)
#define SCREEN_SIZE_Y (720)

#define PADDLE_MOVEMENT_SPEED (0.25f)
#define PADDLE_SIZE_Y (250)
#define PADDLE_MAX_Y_POSITION (SCREEN_SIZE_Y - PADDLE_SIZE_Y)

// System variables
XScuGic g_GlobalInterruptController;
XGpio g_InputGPIO;

// Global Variables
uint8_t g_VSyncTriggered = 0;
uint8_t g_InputState = 0;

float g_RedPaddleYPosition = 0.0f;
float g_BluePaddleYPosition = 0.0f;

void updateInputState();
void updatePaddlePositions();

void setBallRenderPosition(uint16_t xPosition, uint16_t yPosition);
void setRedPaddleRenderPosition(uint16_t yPosition);
void setBluePaddleRenderPosition(uint16_t yPosition);

int setupInputGPIO();
int setupInterruptController();
int setupInterruptSystem(XScuGic* const interruptController);

void enableVSyncInterrupt();
void disableVSyncInterrupt();

void handleVSyncInterrupt(void* const callbackInfo); // NOTE: callbackInfo contains the interrupt controller

int main() {
    int status = XST_SUCCESS;

    // Setup the button input GPIO device
    status = setupInputGPIO();
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Setup the interrupt controller and its interrupts
    status = setupInterruptController();
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // TODO: Setup the paddle positions and such

    // Continually run the game
    while (1) {
        // Update the input state of the players
        updateInputState();

        // Update the position of the paddles
        updatePaddlePositions();

        // Wait until vsync has been triggered
        enableVSyncInterrupt();
        while (!g_VSyncTriggered) { }
        g_VSyncTriggered = 0;

        // Update the position of the game elements on screen
        setBallRenderPosition(0, 0);
        setRedPaddleRenderPosition((uint16_t) (g_RedPaddleYPosition));
        setBluePaddleRenderPosition((uint16_t) (g_BluePaddleYPosition));
    }

    return XST_SUCCESS;
}

void updateInputState() {
    // Get the current state of the button input
    g_InputState = XGpio_DiscreteRead(&g_InputGPIO, 1);
}

void updatePaddlePositions() {
    const float redPaddleMoveDirection = (float) ((g_InputState >> 2) & 1) - ((g_InputState >> 3) & 1);
    const float bluePaddleMoveDirection = (float) ((g_InputState >> 0) & 1) - ((g_InputState >> 1) & 1);

    const float redPaddleMoveDelta = redPaddleMoveDirection * PADDLE_MOVEMENT_SPEED;
    const float bluePaddleMoveDelta = bluePaddleMoveDirection * PADDLE_MOVEMENT_SPEED;

    // Move the red paddle (clamping it to the top and bottom of the screen)
    if (redPaddleMoveDirection < 0 && (-redPaddleMoveDelta) >= g_RedPaddleYPosition) {
        g_RedPaddleYPosition = 0;
    } else {
        g_RedPaddleYPosition += redPaddleMoveDelta;
        if (g_RedPaddleYPosition > PADDLE_MAX_Y_POSITION) {
            g_RedPaddleYPosition = PADDLE_MAX_Y_POSITION;
        }
    }

    // Move the blue paddle (clamping it to the top and bottom of the screen)
    if (bluePaddleMoveDirection < 0 && (-bluePaddleMoveDelta) >= g_BluePaddleYPosition) {
        g_BluePaddleYPosition = 0;
    } else {
        g_BluePaddleYPosition += bluePaddleMoveDelta;
        if (g_BluePaddleYPosition > PADDLE_MAX_Y_POSITION) {
            g_BluePaddleYPosition = PADDLE_MAX_Y_POSITION;
        }
    }
}

void setBallRenderPosition(const uint16_t xPosition, const uint16_t yPosition) {
    // Extract the bytes from the positions
    const uint8_t lowerXByte = (xPosition & 0x00FF);
    const uint8_t upperXByte = (xPosition & 0xFF00) >> 8;

    const uint8_t lowerYByte = (yPosition & 0x00FF);
    const uint8_t upperYByte = (yPosition & 0xFF00) >> 8;

    // Write the X and Y position bytes to the ball position register in PL land
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 0, lowerXByte);
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 1, upperXByte);
    
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 2, lowerYByte);
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 3, upperYByte);
}

void setRedPaddleRenderPosition(const uint16_t yPosition) {
    // Extract the bytes from the y position
    const uint8_t lowerYByte = (yPosition & 0x00FF);
    const uint8_t upperYByte = (yPosition & 0xFF00) >> 8;

    // Write the Y position bytes to the red paddle position register in PL land
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 4, lowerYByte);
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 5, upperYByte);
}

void setBluePaddleRenderPosition(const uint16_t yPosition) {
    // Extract the bytes from the y position
    const uint8_t lowerYByte = (yPosition & 0x00FF);
    const uint8_t upperYByte = (yPosition & 0xFF00) >> 8;

    // Write the Y position bytes to the blue paddle position register in PL land
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 6, lowerYByte);
    Xil_Out8(XPAR_AXI_WRITEONLY_PERIPHERALS_BASEADDR + 7, upperYByte);
}

int setupInterruptController() {
    int status = XST_SUCCESS;
    
    // Get the config for the global interrupt controller
    XScuGic_Config* const interruptControllerConfig = XScuGic_LookupConfig(XPAR_XSCUGIC_0_BASEADDR);
    if (interruptControllerConfig == NULL) {
        return XST_FAILURE;
    }

    // Attempt to configure the global interrupt controller
    status = XScuGic_CfgInitialize(&g_GlobalInterruptController, interruptControllerConfig, interruptControllerConfig->CpuBaseAddress);
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Ensure the global interrupt controller was actually built successfully
    status = XScuGic_SelfTest(&g_GlobalInterruptController);
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Setup the interrupt system
    status = setupInterruptSystem(&g_GlobalInterruptController);
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Connect the V-Sync interrupt
    status = XScuGic_Connect(
        &g_GlobalInterruptController, 
        F2P_V_SYNC_INTERRUPT_ID, 
        (Xil_ExceptionHandler) handleVSyncInterrupt, 
        (void*) &g_GlobalInterruptController
    );
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Enable the V-Sync interrupt
    XScuGic_Enable(&g_GlobalInterruptController, F2P_V_SYNC_INTERRUPT_ID);

    return XST_SUCCESS;
}

int setupInputGPIO() {
    int status = XST_SUCCESS;
    
    // Get the config for the input GPIO device
    XGpio_Config* gpioConfig = XGpio_LookupConfig(XPAR_AXI_GPIO_BASEADDR);
    if (gpioConfig == NULL) {
        return XST_FAILURE;
    }

    // Initialize the input GPIO instance
    status = XGpio_CfgInitialize(&g_InputGPIO, gpioConfig, gpioConfig->BaseAddress);
    if (status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    // Set the data direction to input
    XGpio_SetDataDirection(&g_InputGPIO, 1, 0b1111);

    return XST_SUCCESS;
}

int setupInterruptSystem(XScuGic* const interruptController) {
    // Connect the interrupt controllers interrupt handler to the hardware interrupt handling logic
    Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT, (Xil_ExceptionHandler) XScuGic_InterruptHandler, interruptController);
    
    // Enable interrupts in the processor
    Xil_ExceptionEnable();

    return XST_SUCCESS;
}

void enableVSyncInterrupt() {
    XScuGic_Enable(&g_GlobalInterruptController, F2P_V_SYNC_INTERRUPT_ID);
}

void disableVSyncInterrupt() {
    XScuGic_Disable(&g_GlobalInterruptController, F2P_V_SYNC_INTERRUPT_ID);
}

// NOTE: callbackInfo contains the interrupt controller
void handleVSyncInterrupt(void* /*const callbackInfo*/) {
    // Disable the interrupt until it is needed again and indicate that a v-sync was received
    disableVSyncInterrupt();
    g_VSyncTriggered = 1;
}
