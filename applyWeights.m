function applyWeights(mdl, blk, W)
%APPLYWEIGHTS Write MPC weights into Adaptive MPC block UserData.
    if ~bdIsLoaded(mdl), load_system(mdl); end
    fullBlk = mdl + "/" + blk;
    ud = get_param(fullBlk, "UserData");
    if ~isstruct(ud), error("UserData is not a struct on block: %s", fullBlk); end
    if isfield(W,"Wy"),   ud.Wy   = W.Wy;   end
    if isfield(W,"Wdu"),  ud.Wdu  = W.Wdu;  end
    if isfield(W,"Wu"),   ud.Wu   = ud.Wu;  end
    if isfield(W,"Wecr"), ud.Wecr = ud.Wecr; end
    set_param(fullBlk, "UserData", ud, "UserDataPersistent", "on");
end
