set scriptPath [file dirname [file normalize [info script]]]
set generatedProjectPath [file join $scriptPath generated/PongHardware]

# Get the location of the Digilent IPs from the user
if {[llength $::argv] > 0} {
  set digilentIPDirectory [lindex $::argv 0]
} elseif {![catch {tk_chooseDirectory -title "Select Digilent IP Folder"}]} {
  set digilentIPDirectory $result
} else {
  error "No Digilent IP folder specified (argument 0, or through the GUI)"
}

# Output the IP folder that is used
puts " ! Using Digilent IP folder: $digilentIPDirectory"
flush stdout

# Create the project
create_project PongHardware $generatedProjectPath -part xc7z020clg400-1
set_property board_part digilentinc.com:zybo-z7-20:part0:1.2 [current_project]
set_property IP_REPO_PATHS $digilentIPDirectory [current_project]
update_ip_catalog -rebuild

# Add the constraints
add_files -fileset constrs_1 -norecurse [file join $scriptPath constraints/Zybo-Z7-Master.xdc]

# Add the IP blocks
source [file join $scriptPath tcl/HDMIConverter.tcl]
source [file join $scriptPath tcl/PixelClockWizard.tcl]
source [file join $scriptPath tcl/ProcessorWrapper.tcl]

# Add all of the source files
# TODO: Automate this using some TCL shenanigans
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/AXI.v]
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/IOController.v]
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/LedDriver.v]
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/PixelProcessor.v]
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/RenderBox.v]
add_files -fileset sources_1 -norecurse [file join $scriptPath sources/VideoGenerator.v]

update_compile_order -fileset sources_1

# TODO: Verify this actually works, ngl
