package main

import (
	"context"
	"encoding/json"
	"fmt"
	"func/pkg/app"
	"func/pkg/logging"
	"func/pkg/results"
	"io"
	"os"

	"github.com/fnproject/fdk-go"
)

func main() {
	fdk.Handle(fdk.HandlerFunc(myHandler))
}

func myHandler(ctx context.Context, in io.Reader, out io.Writer) {
	logger := logging.NewLogger(os.Getenv("LOG_LEVEL"))

	msg, err := app.Run(ctx)
	if err != nil {
		s := fmt.Sprintf("LicenseExcluded run failed: %v", err)
		logger.Error(s)
		sendError(out, s)
		return
	}
	logger.Info("invoke complete", "result", msg.JsonEncode())

	if err := json.NewEncoder(out).Encode(msg); err != nil {
		logger.Error("failed to write response", "error", err)
	}
}

func sendError(out io.Writer, message string) {
	msg := results.Result{Error: message}

	if err := json.NewEncoder(out).Encode(&msg); err != nil {
		logging.NewLogger(os.Getenv("LOG_LEVEL")).Error("failed to write error response", "error", err)
	}
}
