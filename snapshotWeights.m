function W = snapshotWeights(mdl, blk)
%SNAPSHOTWEIGHTS Read MPC weights from Adaptive MPC block UserData.
    if ~bdIsLoaded(mdl), load_system(mdl); end
    fullBlk = mdl + "/" + blk;
    ud = get_param(fullBlk, "UserData");
    if ~isstruct(ud), error("UserData is not a struct on block: %s", fullBlk); end
    W = struct();
    if isfield(ud,"Wy"),   W.Wy   = ud.Wy;   end
    if isfield(ud,"Wdu"),  W.Wdu  = ud.Wdu;  end
    if isfield(ud,"Wu"),   W.Wu   = ud.Wu;   end
    if isfield(ud,"Wecr"), W.Wecr = ud.Wecr; end
    if ~isfield(W,"Wy") || ~isfield(W,"Wdu")
        error("Could not find Wy/Wdu in UserData for block: %s", fullBlk);
    end
end
