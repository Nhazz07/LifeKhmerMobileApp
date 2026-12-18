package com.lifekhmer.foodanalysis.service;

public interface ImageStorage {

    boolean isConfigured();

    StoredImage store(byte[] content, String contentType, String originalFilename);

    record StoredImage(String url, String publicId) {
    }
}
