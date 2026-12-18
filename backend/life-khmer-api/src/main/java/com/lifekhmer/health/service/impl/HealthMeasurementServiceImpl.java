package com.lifekhmer.health.service.impl;

import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.common.exception.BadRequestException;
import com.lifekhmer.common.exception.ResourceNotFoundException;
import com.lifekhmer.health.dto.request.MeasurementRequest;
import com.lifekhmer.health.dto.response.MeasurementResponse;
import com.lifekhmer.health.entity.HealthMeasurement;
import com.lifekhmer.health.entity.MeasurementType;
import com.lifekhmer.health.mapper.HealthMeasurementMapper;
import com.lifekhmer.health.repository.HealthMeasurementRepository;
import com.lifekhmer.health.service.HealthMeasurementService;
import com.lifekhmer.security.CurrentUserService;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class HealthMeasurementServiceImpl implements HealthMeasurementService {

    private final HealthMeasurementRepository repo;
    private final UserRepository users;
    private final HealthMeasurementMapper mapper;
    private final CurrentUserService currentUserService;

    @Override
    @Transactional
    public MeasurementResponse create(MeasurementRequest request) {
        validate(request);

        HealthMeasurement measurement = new HealthMeasurement();
        measurement.setUser(users.findById(currentUserService.getCurrentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User profile not found")));
        mapper.apply(measurement, request);

        return mapper.response(repo.save(measurement));
    }

    @Override
    @Transactional(readOnly = true)
    public MeasurementResponse get(UUID id) {
        return mapper.response(owned(id));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<MeasurementResponse> list(
            MeasurementType type,
            LocalDate from,
            LocalDate to,
            int page,
            int size) {
        LocalDateTime start = (from == null ? LocalDate.of(1970, 1, 1) : from).atStartOfDay();
        LocalDateTime end = (to == null ? LocalDate.now() : to).plusDays(1).atStartOfDay();

        Pageable pageable = PageRequest.of(
                Math.max(page, 0),
                Math.min(Math.max(size, 1), 100),
                Sort.by(Sort.Direction.DESC, "recordedAt")
        );

        UUID userId = currentUserService.getCurrentUserId();
        return (type == null
                ? repo.findByUserIdAndRecordedAtBetween(userId, start, end, pageable)
                : repo.findByUserIdAndMeasurementTypeAndRecordedAtBetween(userId, type, start, end, pageable))
                .map(mapper::response);
    }

    @Override
    @Transactional
    public MeasurementResponse update(UUID id, MeasurementRequest request) {
        validate(request);

        HealthMeasurement measurement = owned(id);
        mapper.apply(measurement, request);

        return mapper.response(measurement);
    }

    @Override
    @Transactional
    public void delete(UUID id) {
        repo.delete(owned(id));
    }

    private HealthMeasurement owned(UUID id) {
        return repo.findByIdAndUserId(id, currentUserService.getCurrentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("Health measurement not found"));
    }

    private void validate(MeasurementRequest request) {
        boolean bloodPressure = request.measurementType() == MeasurementType.BLOOD_PRESSURE;

        if (bloodPressure != (request.secondaryValue() != null)) {
            throw new BadRequestException("Blood pressure requires both systolic and diastolic values");
        }

        if (!bloodPressure && request.secondaryValue() != null) {
            throw new BadRequestException("A secondary value is only supported for blood pressure");
        }
    }
}
