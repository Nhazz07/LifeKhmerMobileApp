package com.lifekhmer.family.controller;

import com.lifekhmer.common.response.ApiResponse;
import com.lifekhmer.family.dto.request.FamilyMemberRequest;
import com.lifekhmer.family.dto.response.FamilyMemberResponse;
import com.lifekhmer.family.service.FamilyMemberService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/family-members")
@RequiredArgsConstructor
public class FamilyMemberController {

    private final FamilyMemberService service;

    @GetMapping
    public ApiResponse<List<FamilyMemberResponse>> list() {
        return new ApiResponse<>(true, "Family members retrieved", service.list());
    }

    @GetMapping("/{id}")
    public ApiResponse<FamilyMemberResponse> get(@PathVariable UUID id) {
        return new ApiResponse<>(true, "Family member retrieved", service.get(id));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<FamilyMemberResponse>> create(
            @Valid @RequestBody FamilyMemberRequest request) {
        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(new ApiResponse<>(true, "Family member added", service.create(request)));
    }

    @PutMapping("/{id}")
    public ApiResponse<FamilyMemberResponse> update(
            @PathVariable UUID id,
            @Valid @RequestBody FamilyMemberRequest request) {
        return new ApiResponse<>(true, "Family member updated", service.update(id, request));
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable UUID id) {
        service.delete(id);
    }
}
