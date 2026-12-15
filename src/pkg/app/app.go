// Package app contains the transport-independent LicenseExcluded run.
package app

import (
	"context"
	"fmt"
	"func/pkg/clients"
	"func/pkg/logging"
	"func/pkg/results"
	"os"

	"github.com/oracle/oci-go-sdk/v65/common/auth"
	"github.com/oracle/oci-go-sdk/v65/identity"
)

// Run discovers subscribed regions and changes eligible resources to BYOL.
func Run(ctx context.Context) (*results.Result, error) {
	provider, err := auth.ResourcePrincipalConfigurationProvider()
	if err != nil {
		return nil, fmt.Errorf("create initial OCI authentication provider: %w", err)
	}
	identityClient, err := identity.NewIdentityClientWithConfigurationProvider(provider)
	if err != nil {
		return nil, fmt.Errorf("create identity client: %w", err)
	}
	tenancyOCID, err := provider.TenancyOCID()
	if err != nil {
		return nil, fmt.Errorf("get tenancy OCID: %w", err)
	}
	regions, err := identityClient.ListRegionSubscriptions(ctx,
		identity.ListRegionSubscriptionsRequest{TenancyId: &tenancyOCID})
	if err != nil {
		return nil, fmt.Errorf("list region subscriptions: %w", err)
	}

	bundle, errs := clients.NewClientBundle(regions.Items)
	result := bundle.ProcessCollection(ctx)
	logger := logging.NewLogger(os.Getenv("LOG_LEVEL"))
	for _, err := range errs {
		logger.Error("regional client setup failed", "error", err)
		result.AddFailures(1)
	}
	return result, nil
}
