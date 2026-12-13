idf_component_register(
    SRCS "main.cpp"
    PRIV_REQUIRES esp_adc esp_driver_usb_serial_jtag esp_timer
    INCLUDE_DIRS "."
)
