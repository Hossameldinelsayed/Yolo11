function tracksBus = JPDA_Struct2Bus(tracksStruct)
%#codegen

% declare output as fixed bus
tracksBus = Simulink.Bus.createMATLABStruct('BusTrackerJPDA');

% copy fields explicitly
tracksBus.NumTracks = tracksStruct.NumTracks;
tracksBus.TrackIDs  = tracksStruct.TrackIDs;
tracksBus.Tracks    = tracksStruct.Tracks;
tracksBus.Time      = tracksStruct.Time;
