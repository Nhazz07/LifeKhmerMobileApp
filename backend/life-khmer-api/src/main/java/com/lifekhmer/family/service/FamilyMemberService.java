package com.lifekhmer.family.service;

import com.lifekhmer.family.dto.request.FamilyMemberRequest;
import com.lifekhmer.family.dto.response.FamilyMemberResponse;

import java.util.List;
import java.util.UUID;

public interface FamilyMemberService {

    List<FamilyMemberResponse> list();

    FamilyMemberResponse get(UUID id);

    FamilyMemberResponse create(FamilyMemberRequest request);

    FamilyMemberResponse update(UUID id, FamilyMemberRequest request);

    void delete(UUID id);
}
