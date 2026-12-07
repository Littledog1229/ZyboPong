#include <stdint.h>
#include <stdlib.h>
#include <xgpio_l.h>
#include <xil_exception.h>
#include <xpseudo_asm_gcc.h>
#include <xstatus.h>

#include "xparameters.h"
#include "xil_io.h"
#include "xscugic.h"
#include "xplatform_info.h"
#include "xgpio.h"

#define F2P_V_SYNC_INTERRUPT_ID (61)

#define SCREEN_SIZE_X (1280)
#define SCREEN_SIZE_Y (720)

#define PADDLE_MOVEMENT_SPEED (4.5f)
#define PADDLE_SIZE_Y (250.0f)
#define PADDLE_MAX_Y_POSITION (SCREEN_SIZE_Y - PADDLE_SIZE_Y)
#define PADDLE_INITIAL_POSITION_Y ((((float) SCREEN_SIZE_Y) / 2.0f) - (PADDLE_SIZE_Y / 2.0f))

#define BALL_SIZE_X (20.0f)
#define BALL_SIZE_Y (20.0f)
#define BALL_INITIAL_POSITION_X ((((float) SCREEN_SIZE_X) / 2.0f) - (BALL_SIZE_X / 2.0f))
#define BALL_INITIAL_POSITION_Y ((((float) SCREEN_SIZE_Y) / 2.0f) - (BALL_SIZE_Y / 2.0f))
#define BALL_INITIAL_VELOCITY_X (5.0f)
#define BALL_INITIAL_VELOCITY_Y (5.0f)

#define PHYSICS_BALL_SUBSTEPS (1)

#define FLASHING_TIME (180)
#define IN_GOAL_TIME (180)

// Game enums
enum BallState : uint8_t {
    ENUM_BALL_STATE_FLASHING, // When the ball is at the center of the screen and flashing
    ENUM_BALL_STATE_IN_PLAY, // When the ball is moving around the screen and can score
    ENUM_BALL_STATE_WAITING_IN_GOAL, // When the ball hits the goal of a player, and is waiting for a second

    ENUM_BALL_STATE_END
};

enum Goal : uint8_t {
    ENUM_GOAL_NONE,
    ENUM_GOAL_RED,
    ENUM_GOAL_BLUE
};

// System variables
XScuGic g_GlobalInterruptController;
XGpio g_InputGPIO;

// Global variables
uint8_t g_VSyncTriggered = 0;
uint8_t g_InputState = 0;

uint8_t g_CurrentBallState = ENUM_BALL_STATE_FLASHING;
uint8_t g_NextBallState = ENUM_BALL_STATE_FLASHING;

uint16_t g_RedScore = 0;
uint16_t g_BlueScore = 0;

float g_BallXPosition = 0.0f;
float g_BallYPosition = 0.0f;

float g_BallXVelocity = BALL_INITIAL_VELOCITY_X;
float g_BallYVelocity = BALL_INITIAL_VELOCITY_Y;

float g_RedPaddleYPosition = 0.0f;
float g_BluePaddleYPosition = 0.0f;

// State variables
uint16_t g_RemainingFlashFrameTime = FLASHING_TIME;
uint16_t g_RemainingTimeInGoal = IN_GOAL_TIME;

// Gameplay functions
void resetGame();

void updateInputState();
void updatePaddlePositions();
void updateBallAndScoring();
void updateRenderState();

void updateBallInFlashingState();
void updateBallInPlayState();
void updateBallInGoalState();

uint8_t areRectanglesOverlapping(
    float rectangleAMinX, 
    float rectangleAMinY, 
    float rectangleAMaxX, 
    float rectangleAMaxY,

    float rectangleBMinX, 
    float rectangleBMinY, 
    float rectangleBMaxX, 
    float rectangleBMaxY
);

// Render functions
void setBallRenderPosition(uint16_t xPosition, uint16_t yPosition);
void setRedPaddleRenderPosition(uint16_t yPosition);
void setBluePaddleRenderPosition(uint16_t yPosition);

// System initialization functions
int setupInputGPIO();
int setupInterruptController();
int setupInterruptSystem(XScuGic* const interruptController);

// Interrupt utility functions
void enableVSyncInterrupt();
void disableVSyncInterrupt();

// Jump tables
void (*BALL_STATE_TABLE[3])(void) = {
    updateBallInFlashingState,
    updateBallInPlayState,
    updateBallInGoalState
};

// Interrupt handlers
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

    // Reset the game state
    resetGame();
    updateRenderState();

    // Continually run the game
    while (1) {
        // Update the input state of the players
        updateInputState();

        // Update the position of the paddles
        updatePaddlePositions();

        // Update the position of the ball (and also handle scoring if it reaches the end of the screen)
        updateBallAndScoring();

        // Wait until vsync has been triggered
        //  . This can happen multiple times, so just wait a little but for now :)
        for (size_t i = 0; i < 100000; i++) {
            asm("nop");
        }
        
        enableVSyncInterrupt();
        while (!g_VSyncTriggered) { }
        g_VSyncTriggered = 0;

        // Update the render state of the game (write everything to PL land)
        updateRenderState();
    }

    return XST_SUCCESS;
}

void resetGame() {
    // Set the position of the game elements to their initial positions
    g_BallXPosition = BALL_INITIAL_POSITION_X;
    g_BallYPosition = BALL_INITIAL_POSITION_Y;

    g_RedPaddleYPosition = PADDLE_INITIAL_POSITION_Y;
    g_BluePaddleYPosition = PADDLE_INITIAL_POSITION_Y;

    // TODO: Other state stuff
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

void updateBallAndScoring() {
    if (g_CurrentBallState >= ENUM_BALL_STATE_END) {
        g_CurrentBallState = ENUM_BALL_STATE_FLASHING;
        g_NextBallState = ENUM_BALL_STATE_FLASHING;
    }

    BALL_STATE_TABLE[g_CurrentBallState]();
    g_CurrentBallState = g_NextBallState;
}

void updateRenderState() {
    // Update the position of the game elements on screen
    setBallRenderPosition((uint16_t) g_BallXPosition, (uint16_t) g_BallYPosition);
    setRedPaddleRenderPosition((uint16_t) (g_RedPaddleYPosition));
    setBluePaddleRenderPosition((uint16_t) (g_BluePaddleYPosition));
}

void updateBallInFlashingState() {
    if (g_RemainingFlashFrameTime > 0) {
        g_RemainingFlashFrameTime--;
    } else {
        g_NextBallState = ENUM_BALL_STATE_IN_PLAY;
    }
}

void updateBallInPlayState() {
    float stepDelta = 1.0f / ((float) PHYSICS_BALL_SUBSTEPS);

    uint8_t hitGoal = ENUM_GOAL_NONE;

    for (size_t i = 0; i < PHYSICS_BALL_SUBSTEPS; i++) {
        // Update the position of the ball
        g_BallXPosition += g_BallXVelocity * stepDelta;
        g_BallYPosition += g_BallYVelocity * stepDelta;

        // Bounce the ball of the edges of the screen
        if (g_BallXPosition < 0.0f) {
            g_BallXPosition = 0.0f;
            g_BallXVelocity = BALL_INITIAL_VELOCITY_X;
            hitGoal = ENUM_GOAL_RED;
            break;
        } else if (g_BallXPosition > ((float) SCREEN_SIZE_X) - BALL_SIZE_X) {
            g_BallXPosition = ((float) SCREEN_SIZE_X - BALL_SIZE_X);
            g_BallXVelocity = -BALL_INITIAL_VELOCITY_X;
            hitGoal = ENUM_GOAL_BLUE;
            break;
        }

        if (g_BallYPosition < 0.0f) {
            g_BallYPosition = -g_BallYPosition;
            g_BallYVelocity = BALL_INITIAL_VELOCITY_Y;
        } else if (g_BallYPosition > ((float) SCREEN_SIZE_Y) - BALL_SIZE_Y) {
            g_BallYPosition = ((float) SCREEN_SIZE_Y - BALL_SIZE_Y) - ((g_BallYPosition + BALL_SIZE_Y) - ((float) SCREEN_SIZE_Y));
            g_BallYVelocity = -BALL_INITIAL_VELOCITY_Y;
        }

        // Calculate the maximum position of the ball
        const uint16_t ballXPositionMax = g_BallXPosition + BALL_SIZE_X;
        const uint16_t ballYPositionMax = g_BallYPosition + BALL_SIZE_Y;

        // Bounce the ball off the appropriate paddle
        if (g_BallXVelocity >= 0.0f) {
            // Calculate the maximum position of the paddle
            const uint16_t bluePaddleXPositionMax = SCREEN_SIZE_X - 200;
            const uint16_t bluePaddleYPositionMax = g_BluePaddleYPosition + PADDLE_SIZE_Y;

            // The ball is going towards the blue paddle
            const uint8_t isBallOverlappingBluePaddle = areRectanglesOverlapping(
                (SCREEN_SIZE_X - 200 - 25),
                g_BluePaddleYPosition,
                bluePaddleXPositionMax,
                bluePaddleYPositionMax,
                g_BallXPosition,
                g_BallYPosition,
                ballXPositionMax,
                ballYPositionMax
            );

            if (isBallOverlappingBluePaddle) {
                // TODO: Update the Y velocity to be a little random
                // TODO: Bounce better
                g_BallXVelocity = -BALL_INITIAL_VELOCITY_X;
            }
        } else {
            // The ball is going towards the red paddle

            // Calculate the maximum position of the paddle
            const uint16_t redPaddleXPositionMax = 200 + 25;
            const uint16_t redPaddleYPositionMax = g_RedPaddleYPosition + PADDLE_SIZE_Y;

            // The ball is going towards the blue paddle
            const uint8_t isBallOverlappingRedPaddle = areRectanglesOverlapping(
                200,
                g_RedPaddleYPosition,
                redPaddleXPositionMax,
                redPaddleYPositionMax,
                g_BallXPosition,
                g_BallYPosition,
                ballXPositionMax,
                ballYPositionMax
            );

            if (isBallOverlappingRedPaddle) {
                // TODO: Update the Y velocity to be a little random
                // TODO: Bounce better
                g_BallXVelocity = BALL_INITIAL_VELOCITY_X;
            }
        }
    }

    // See if scoring needs to happen
    if (hitGoal == ENUM_GOAL_NONE) {
        return;
    }

    // The ball hit one of the goals, determine who to award a point
    // TODO: Move state initialization elsewhere
    g_RedScore += (hitGoal == ENUM_GOAL_BLUE);
    g_BlueScore += (hitGoal == ENUM_GOAL_RED);

    g_NextBallState = ENUM_BALL_STATE_WAITING_IN_GOAL;
    g_RemainingTimeInGoal = IN_GOAL_TIME;
}

void updateBallInGoalState() {
    if (g_RemainingTimeInGoal > 0) {
        g_RemainingTimeInGoal--;
    } else {
        g_NextBallState = ENUM_BALL_STATE_FLASHING;

        // TODO: Move elsewhere
        g_RemainingFlashFrameTime = FLASHING_TIME;
        g_BallXPosition = BALL_INITIAL_POSITION_X;
        g_BallYPosition = BALL_INITIAL_POSITION_Y;
    }
}

uint8_t areRectanglesOverlapping(
    const float rectangleAMinX, 
    const float rectangleAMinY, 
    const float rectangleAMaxX, 
    const float rectangleAMaxY,

    const float rectangleBMinX, 
    const float rectangleBMinY, 
    const float rectangleBMaxX, 
    const float rectangleBMaxY
) {
    uint8_t isOverlappingX = rectangleAMinX <= rectangleBMaxX && rectangleAMaxX >= rectangleBMinX;
    uint8_t isOverlappingY = rectangleAMinY <= rectangleBMaxY && rectangleAMaxY >= rectangleBMinY;

    return isOverlappingX && isOverlappingY;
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
