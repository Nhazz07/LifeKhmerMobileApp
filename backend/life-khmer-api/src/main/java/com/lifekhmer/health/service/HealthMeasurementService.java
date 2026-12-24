package com.lifekhmer.health.service;

import com.lifekhmer.health.dto.request.MeasurementRequest;
import com.lifekhmer.health.dto.response.MeasurementResponse;
import com.lifekhmer.health.entity.MeasurementType;
import org.springframework.data.domain.Page;

import java.time.LocalDate;
import java.util.UUID;

public interface HealthMeasurementService {
    MeasurementResponse create(MeasurementRequest request);

    MeasurementResponse get(UUID id);

    Page<MeasurementResponse> list(MeasurementType type, LocalDate from, LocalDate to, UUID familyMemberId, int page, int size);

    MeasurementResponse update(UUID id, MeasurementRequest request);

    void delete(UUID id);
}
