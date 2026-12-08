# 2026-12-08T02:47:00.034247300
import vitis

client = vitis.create_client()
client.set_workspace(path="PongSoftware")

client.delete_component(name="PongPlatform")

client.delete_component(name="PongPlatform")

platform = client.create_platform_component(name = "PongPlatform",hw_design = "$COMPONENT_LOCATION/../../PongHardware/generated/PongHardware/ProcessorWrapper_wrapper.xsa",os = "standalone",cpu = "ps7_cortexa9_0",domain_name = "standalone_ps7_cortexa9_0",compiler = "gcc")

platform = client.get_component(name="PongPlatform")
status = platform.build()

comp = client.get_component(name="PongApplicationWorking")
status = comp.update_platform(platform="$COMPONENT_LOCATION/../PongPlatform/export/PongPlatform/PongPlatform.xpfm")

status = platform.build()

comp = client.get_component(name="PongApplicationWorking")
comp.build()

