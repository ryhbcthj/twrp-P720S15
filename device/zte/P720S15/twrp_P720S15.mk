$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/embedded.mk)
$(call inherit-product-if-exists, $(SRC_TARGET_DIR)/product/generic_ramdisk.mk)
$(call inherit-product-if-exists, vendor/twrp/config/common.mk)

PRODUCT_DEVICE := P720S15
PRODUCT_NAME := twrp_P720S15
PRODUCT_BRAND := ZTE
PRODUCT_MODEL := ZTE 7551N
PRODUCT_MANUFACTURER := ZTE

PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware=ums9620_2h10 \
    ro.board.platform=ums9620 \
    ro.twrp.target.devices=P720S15

$(call inherit-product, device/zte/P720S15/device.mk)