#!/bin/sh
# ==============================================================================
# Safe Foreign Whyred Bloat Cleanup Helper for Tulip ROM Ports
# Run ONLY on unpacked /vendor and /product folders before repacking images.
# Usage: ./clean_whyred_bloat.sh /path/to/vendor /path/to/product
# ==============================================================================
set -e

VENDOR_DIR="$1"
PRODUCT_DIR="$2"

if [ -n "$VENDOR_DIR" ] && [ -d "$VENDOR_DIR/lib" ]; then
  echo "[1/2] Cleaning unused whyred camera/actuator libs in $VENDOR_DIR/lib..."
  rm -fv "$VENDOR_DIR"/lib/libactuator_whyred_*.so
  rm -fv "$VENDOR_DIR"/lib/libmmcamera_whyred_*.so
  rm -fv "$VENDOR_DIR"/lib/libchromatix_whyred_*.so

  # IMPORTANT — DO NOT DELETE these shared/legacy dependencies unless replaced cleanly:
  # - $VENDOR_DIR/etc/init/bouquet/tulip.rc  (imported at runtime by init.qcom.rc)
  # - $VENDOR_DIR/overlay/*__infinity_bouquet* (unless native tulip RROs cover all keys)
  # - $VENDOR_DIR/bin/hw/*keymaster* / *gatekeeper* pairs (verify .rc triggers first)
fi

if [ -n "$PRODUCT_DIR" ] && [ -d "$PRODUCT_DIR/overlay" ]; then
  echo "[2/2] Removing leftover *__voltage_whyred* product overlays in $PRODUCT_DIR/overlay..."
  # First priority (broken clean-boot idmap2d APKs):
  #   DeviceDiagnostics, IntentResolver, ManagedProvisioning, Seedvault
  # Remaining 21 foreign whyred product RROs (~12.5 MB total):
  rm -fv "$PRODUCT_DIR"/overlay/*__voltage_whyred__auto_generated_rro_product.apk
fi

echo "Cleanup finished. Verify build.prop files keep 0644 permissions before packing!"
