package com.lifekhmer.family.service.impl;

import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.common.exception.ResourceNotFoundException;
import com.lifekhmer.family.dto.request.FamilyMemberRequest;
import com.lifekhmer.family.dto.response.FamilyMemberResponse;
import com.lifekhmer.family.entity.FamilyMember;
import com.lifekhmer.family.mapper.FamilyMemberMapper;
import com.lifekhmer.family.repository.FamilyMemberRepository;
import com.lifekhmer.family.service.FamilyMemberService;
import com.lifekhmer.security.CurrentUserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class FamilyMemberServiceImpl implements FamilyMemberService {

    private final FamilyMemberRepository repository;
    private final UserRepository userRepository;
    private final FamilyMemberMapper mapper;
    private final CurrentUserService currentUserService;

    @Override
    @Transactional(readOnly = true)
    public List<FamilyMemberResponse> list() {
        return repository.findByOwnerIdOrderByCreatedAtAsc(currentUserService.getCurrentUserId())
                .stream()
                .map(mapper::toResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public FamilyMemberResponse get(UUID id) {
        return mapper.toResponse(owned(id));
    }

    @Override
    @Transactional
    public FamilyMemberResponse create(FamilyMemberRequest request) {
        UUID ownerId = currentUserService.getCurrentUserId();
        FamilyMember member = new FamilyMember();
        member.setOwner(userRepository.findById(ownerId)
                .orElseThrow(() -> new ResourceNotFoundException("User profile not found")));
        mapper.apply(member, request);
        return mapper.toResponse(repository.save(member));
    }

    @Override
    @Transactional
    public FamilyMemberResponse update(UUID id, FamilyMemberRequest request) {
        FamilyMember member = owned(id);
        mapper.apply(member, request);
        return mapper.toResponse(member);
    }

    @Override
    @Transactional
    public void delete(UUID id) {
        repository.delete(owned(id));
    }

    private FamilyMember owned(UUID id) {
        return repository.findByIdAndOwnerId(id, currentUserService.getCurrentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("Family member not found"));
    }
}
