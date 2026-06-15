
const double COMMON_MARGIN_LENGTH = 20;

// Phase 1 - Service UUID
const String APP_OTA_SERVICE_UID = "5265616C-6D70-6761-2D49-6E73696465AA";
// Phase 1 - Write characteristic UUID
const String APP_OTA_WRITE_UID = "5265616C-6D71-6761-2D49-6E73696465AA";
// Phase 1 - Version info characteristic UUID
const String APP_OTA_VERSION_UID = "5265616C-6D72-6761-2D49-6E73696465AA";
// Phase 1 - Notify characteristic UUID
const String APP_OTA_NOTIFY = "5265616C-6D73-6761-2D49-6E73696465AA";

// Phase 2 - Service UUID
const String BOOT_OTA_SERVICE_UID = "5265616C-6D65-6761-2D49-6E73696465AA";
// Phase 2 - Command UUID
const String BOOT_OTA_CMD_UID = "5265616C-6D66-6761-2D49-6E73696465AA";
// Phase 2 - Response UUID
const String BOOT_OTA_ASK_UID = "5265616C-6D67-6761-2D49-6E73696465AA";

// Phase 1 notification codes
const String ASK_STATE_SUCC = "0";// Upgrade started successfully
const String ASK_STATE_FAIL_MAC = "1";// Invalid random address written
const String ASK_STATE_FAIL_CODE = "2";// MAC code authentication failed; device MAC code does not match user setting

// Phase 2 notification codes
const String ASK_STATE_UNKNOW = "1";// Unknown command received during upgrade
const String ASK_STATE_NOT_EXPECT = "2";// Unexpected packet type received
const String ASK_STATE_FCS_ERROR = "3";// FCS mismatch after receiving a block
const String ASK_STATE_ADDR_INVALID = "4";// Illegal target address in packet
const String ASK_STATE_CREDIT_ERROR = "5";// Invalid credit code written during upgrade


// New version Service UUIDs
// Phase 1 - Service UUID
const String APP_OTA_SERVICE_UID_V2 = "5265616C-6D80-6761-2D49-6E73696465AA";
// Phase 1 - Write characteristic UUID
const String APP_OTA_WRITE_UID_V2 = "5265616C-6D81-6761-2D49-6E73696465AA";
// Phase 1 - Version info characteristic UUID
const String APP_OTA_VERSION_UID_V2 = "5265616C-6D82-6761-2D49-6E73696465AA";
// Phase 1 - Notify characteristic UUID
const String APP_OTA_NOTIFY_V2 = "5265616C-6D83-6761-2D49-6E73696465AA";